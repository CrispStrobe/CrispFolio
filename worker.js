(function dartProgram(){function copyProperties(a,b){var s=Object.keys(a)
for(var r=0;r<s.length;r++){var q=s[r]
b[q]=a[q]}}function mixinPropertiesHard(a,b){var s=Object.keys(a)
for(var r=0;r<s.length;r++){var q=s[r]
if(!b.hasOwnProperty(q)){b[q]=a[q]}}}function mixinPropertiesEasy(a,b){Object.assign(b,a)}var z=function(){var s=function(){}
s.prototype={p:{}}
var r=new s()
if(!(Object.getPrototypeOf(r)&&Object.getPrototypeOf(r).p===s.prototype.p))return false
try{if(typeof navigator!="undefined"&&typeof navigator.userAgent=="string"&&navigator.userAgent.indexOf("Chrome/")>=0)return true
if(typeof version=="function"&&version.length==0){var q=version()
if(/^\d+\.\d+\.\d+\.\d+$/.test(q))return true}}catch(p){}return false}()
function inherit(a,b){a.prototype.constructor=a
a.prototype["$i"+a.name]=a
if(b!=null){if(z){Object.setPrototypeOf(a.prototype,b.prototype)
return}var s=Object.create(b.prototype)
copyProperties(a.prototype,s)
a.prototype=s}}function inheritMany(a,b){for(var s=0;s<b.length;s++){inherit(b[s],a)}}function mixinEasy(a,b){mixinPropertiesEasy(b.prototype,a.prototype)
a.prototype.constructor=a}function mixinHard(a,b){mixinPropertiesHard(b.prototype,a.prototype)
a.prototype.constructor=a}function lazy(a,b,c,d){var s=a
a[b]=s
a[c]=function(){if(a[b]===s){a[b]=d()}a[c]=function(){return this[b]}
return a[b]}}function lazyFinal(a,b,c,d){var s=a
a[b]=s
a[c]=function(){if(a[b]===s){var r=d()
if(a[b]!==s){A.JC(b)}a[b]=r}var q=a[b]
a[c]=function(){return q}
return q}}function makeConstList(a,b){if(b!=null)A.d(a,b)
a.$flags=7
return a}function convertToFastObject(a){function t(){}t.prototype=a
new t()
return a}function convertAllToFastObject(a){for(var s=0;s<a.length;++s){convertToFastObject(a[s])}}var y=0
function instanceTearOffGetter(a,b){var s=null
return a?function(c){if(s===null)s=A.yj(b)
return new s(c,this)}:function(){if(s===null)s=A.yj(b)
return new s(this,null)}}function staticTearOffGetter(a){var s=null
return function(){if(s===null)s=A.yj(a).prototype
return s}}var x=0
function tearOffParameters(a,b,c,d,e,f,g,h,i,j){if(typeof h=="number"){h+=x}return{co:a,iS:b,iI:c,rC:d,dV:e,cs:f,fs:g,fT:h,aI:i||0,nDA:j}}function installStaticTearOff(a,b,c,d,e,f,g,h){var s=tearOffParameters(a,true,false,c,d,e,f,g,h,false)
var r=staticTearOffGetter(s)
a[b]=r}function installInstanceTearOff(a,b,c,d,e,f,g,h,i,j){c=!!c
var s=tearOffParameters(a,false,c,d,e,f,g,h,i,!!j)
var r=instanceTearOffGetter(c,s)
a[b]=r}function setOrUpdateInterceptorsByTag(a){var s=v.interceptorsByTag
if(!s){v.interceptorsByTag=a
return}copyProperties(a,s)}function setOrUpdateLeafTags(a){var s=v.leafTags
if(!s){v.leafTags=a
return}copyProperties(a,s)}function updateTypes(a){var s=v.types
var r=s.length
s.push.apply(s,a)
return r}function updateHolder(a,b){copyProperties(b,a)
return a}var hunkHelpers=function(){var s=function(a,b,c,d,e){return function(f,g,h,i){return installInstanceTearOff(f,g,a,b,c,d,[h],i,e,false)}},r=function(a,b,c,d){return function(e,f,g,h){return installStaticTearOff(e,f,a,b,c,[g],h,d)}}
return{inherit:inherit,inheritMany:inheritMany,mixin:mixinEasy,mixinHard:mixinHard,installStaticTearOff:installStaticTearOff,installInstanceTearOff:installInstanceTearOff,_instance_0u:s(0,0,null,["$0"],0),_instance_1u:s(0,1,null,["$1"],0),_instance_2u:s(0,2,null,["$2"],0),_instance_0i:s(1,0,null,["$0"],0),_instance_1i:s(1,1,null,["$1"],0),_instance_2i:s(1,2,null,["$2"],0),_static_0:r(0,null,["$0"],0),_static_1:r(1,null,["$1"],0),_static_2:r(2,null,["$2"],0),makeConstList:makeConstList,lazy:lazy,lazyFinal:lazyFinal,updateHolder:updateHolder,convertToFastObject:convertToFastObject,updateTypes:updateTypes,setOrUpdateInterceptorsByTag:setOrUpdateInterceptorsByTag,setOrUpdateLeafTags:setOrUpdateLeafTags}}()
function initializeDeferredHunk(a){x=v.types.length
a(hunkHelpers,v,w,$)}var J={
yv(a,b,c,d){return{i:a,p:b,e:c,x:d}},
vW(a){var s,r,q,p,o,n="_$dart_js",m=a[v.dispatchPropertyName]
if(m==null)if($.yr==null){A.J1()
m=a[v.dispatchPropertyName]}if(m!=null){s=m.p
if(!1===s)return m.i
if(!0===s)return a
r=Object.getPrototypeOf(a)
if(s===r)return m.i
if(m.e===r)throw A.e(A.zW("Return interceptor for "+A.B(s(a,m))))}q=a.constructor
if(q==null)p=null
else{o=$.tl
if(o==null)o=$.tl=A.vV(n)
p=q[o]}if(p!=null)return p
p=A.Jc(a)
if(p!=null)return p
if(typeof a=="function")return B.cL
s=Object.getPrototypeOf(a)
if(s==null)return B.bh
if(s===Object.prototype)return B.bh
if(typeof q=="function"){o=$.tl
if(o==null)o=$.tl=A.vV(n)
Object.defineProperty(q,o,{value:B.aj,enumerable:false,writable:true,configurable:true})
return B.aj}return B.aj},
nJ(a,b){if(a<0||a>4294967295)throw A.e(A.aH(a,0,4294967295,"length",null))
return J.zk(new Array(a),b)},
nK(a,b){if(a<0)throw A.e(A.aY("Length must be a non-negative integer: "+a,null))
return A.d(new Array(a),b.h("p<0>"))},
eh(a,b){if(a<0)throw A.e(A.aY("Length must be a non-negative integer: "+a,null))
return A.d(new Array(a),b.h("p<0>"))},
zk(a,b){var s=A.d(a,b.h("p<0>"))
s.$flags=1
return s},
DO(a,b){var s=t.hO
return J.yT(s.a(a),s.a(b))},
zl(a){if(a<256)switch(a){case 9:case 10:case 11:case 12:case 13:case 32:case 133:case 160:return!0
default:return!1}switch(a){case 5760:case 8192:case 8193:case 8194:case 8195:case 8196:case 8197:case 8198:case 8199:case 8200:case 8201:case 8202:case 8232:case 8233:case 8239:case 8287:case 12288:case 65279:return!0
default:return!1}},
zm(a,b){var s,r
for(s=a.length;b<s;){r=a.charCodeAt(b)
if(r!==32&&r!==13&&!J.zl(r))break;++b}return b},
zn(a,b){var s,r,q
for(s=a.length;b>0;b=r){r=b-1
if(!(r<s))return A.a(a,r)
q=a.charCodeAt(r)
if(q!==32&&q!==13&&!J.zl(q))break}return b},
eO(a){if(typeof a=="number"){if(Math.floor(a)==a)return J.f7.prototype
return J.hl.prototype}if(typeof a=="string")return J.dF.prototype
if(a==null)return J.hk.prototype
if(typeof a=="boolean")return J.hj.prototype
if(Array.isArray(a))return J.p.prototype
if(typeof a!="object"){if(typeof a=="function")return J.d6.prototype
if(typeof a=="symbol")return J.fa.prototype
if(typeof a=="bigint")return J.f9.prototype
return a}if(a instanceof A.A)return a
return J.vW(a)},
X(a){if(typeof a=="string")return J.dF.prototype
if(a==null)return a
if(Array.isArray(a))return J.p.prototype
if(typeof a!="object"){if(typeof a=="function")return J.d6.prototype
if(typeof a=="symbol")return J.fa.prototype
if(typeof a=="bigint")return J.f9.prototype
return a}if(a instanceof A.A)return a
return J.vW(a)},
ae(a){if(a==null)return a
if(Array.isArray(a))return J.p.prototype
if(typeof a!="object"){if(typeof a=="function")return J.d6.prototype
if(typeof a=="symbol")return J.fa.prototype
if(typeof a=="bigint")return J.f9.prototype
return a}if(a instanceof A.A)return a
return J.vW(a)},
IL(a){if(typeof a=="number"){if(Math.floor(a)==a)return J.f7.prototype
return J.hl.prototype}if(a==null)return a
if(!(a instanceof A.A))return J.dN.prototype
return a},
Bv(a){if(typeof a=="number")return J.f8.prototype
if(typeof a=="string")return J.dF.prototype
if(a==null)return a
if(!(a instanceof A.A))return J.dN.prototype
return a},
mA(a){if(typeof a=="string")return J.dF.prototype
if(a==null)return a
if(!(a instanceof A.A))return J.dN.prototype
return a},
cR(a){if(a==null)return a
if(typeof a!="object"){if(typeof a=="function")return J.d6.prototype
if(typeof a=="symbol")return J.fa.prototype
if(typeof a=="bigint")return J.f9.prototype
return a}if(a instanceof A.A)return a
return J.vW(a)},
mD(a,b){if(typeof a=="number"&&typeof b=="number")return a+b
return J.Bv(a).a5(a,b)},
H(a,b){if(a==null)return b==null
if(typeof a!="object")return b!=null&&a===b
return J.eO(a).H(a,b)},
al(a,b){if(typeof b==="number")if(Array.isArray(a)||typeof a=="string"||A.J6(a,a[v.dispatchPropertyName]))if(b>>>0===b&&b<a.length)return a[b]
return J.X(a).i(a,b)},
dw(a,b,c){return J.ae(a).m(a,b,c)},
by(a,b){return J.ae(a).j(a,b)},
xa(a,b){return J.mA(a).am(a,b)},
D2(a,b,c){return J.mA(a).cY(a,b,c)},
N(a){return J.cR(a).iE(a)},
xb(a,b,c){return J.cR(a).dV(a,b,c)},
D3(a){return J.cR(a).iF(a)},
D4(a,b,c){return J.cR(a).dW(a,b,c)},
D5(a,b,c){return J.cR(a).iG(a,b,c)},
D6(a,b,c){return J.cR(a).iH(a,b,c)},
yS(a,b,c){return J.cR(a).iI(a,b,c)},
eT(a){return J.cR(a).iJ(a)},
cU(a,b,c){return J.cR(a).dX(a,b,c)},
aq(a,b){return J.ae(a).c7(a,b)},
yT(a,b){return J.Bv(a).aj(a,b)},
D7(a,b){return J.X(a).q(a,b)},
fY(a,b){return J.ae(a).a4(a,b)},
D8(a,b,c,d){return J.ae(a).ap(a,b,c,d)},
D9(a,b){return J.ae(a).a_(a,b)},
Da(a){return J.ae(a).gdT(a)},
xc(a){return J.cR(a).gA(a)},
Db(a){return J.ae(a).gqk(a)},
jb(a){return J.ae(a).gE(a)},
bB(a){return J.eO(a).gO(a)},
cV(a){return J.X(a).gW(a)},
xd(a){return J.X(a).gad(a)},
x(a){return J.ae(a).gu(a)},
fZ(a){return J.ae(a).gD(a)},
L(a){return J.X(a).gl(a)},
xe(a){return J.cR(a).gji(a)},
yU(a){return J.ae(a).gec(a)},
Dc(a){return J.eO(a).gaA(a)},
Dd(a){if(typeof a==="number")return a>0?1:a<0?-1:a
return J.IL(a).gfY(a)},
De(a,b,c){return J.ae(a).dn(a,b,c)},
Df(a){return J.ae(a).bD(a)},
mE(a,b){return J.ae(a).T(a,b)},
xf(a,b,c){return J.ae(a).aX(a,b,c)},
Dg(a,b,c){return J.mA(a).jn(a,b,c)},
yV(a,b){return J.ae(a).aH(a,b)},
xg(a){return J.ae(a).ca(a)},
Dh(a,b){return J.X(a).sl(a,b)},
yW(a,b,c,d,e){return J.ae(a).N(a,b,c,d,e)},
dx(a,b){return J.ae(a).a9(a,b)},
yX(a,b){return J.ae(a).ah(a,b)},
yY(a,b){return J.mA(a).bK(a,b)},
eU(a,b){return J.ae(a).aJ(a,b)},
jc(a){return J.ae(a).aF(a)},
Di(a){return J.ae(a).cb(a)},
cH(a){return J.eO(a).p(a)},
Dj(a){return J.mA(a).Z(a)},
Dk(a,b){return J.ae(a).ee(a,b)},
jP:function jP(){},
hj:function hj(){},
hk:function hk(){},
hm:function hm(){},
dH:function dH(){},
kk:function kk(){},
dN:function dN(){},
d6:function d6(){},
f9:function f9(){},
fa:function fa(){},
p:function p(a){this.$ti=a},
jQ:function jQ(){},
nL:function nL(a){this.$ti=a},
b0:function b0(a,b,c){var _=this
_.a=a
_.b=b
_.c=0
_.d=null
_.$ti=c},
f8:function f8(){},
f7:function f7(){},
hl:function hl(){},
dF:function dF(){}},A={xr:function xr(){},
EF(a){var s,r=a.a
if(!B.b.J(r,"_"))return r
s=B.b.aT(r,"@")
if(s===-1)return r
return B.b.v(r,0,s)},
f0(a,b,c){if(t.he.b(a))return new A.ii(a,b.h("@<0>").t(c).h("ii<1,2>"))
return new A.e6(a,b.h("@<0>").t(c).h("e6<1,2>"))},
zp(a){return new A.dG("Field '"+a+"' has been assigned during initialization.")},
DT(a){return new A.dG("Field '"+a+"' has not been initialized.")},
jX(a){return new A.dG("Local '"+a+"' has not been initialized.")},
DS(a){return new A.dG("Field '"+a+"' has already been initialized.")},
vX(a){var s,r=a^48
if(r<=9)return r
s=a|32
if(97<=s&&s<=102)return s-87
return-1},
dd(a,b){a=a+b&536870911
a=a+((a&524287)<<10)&536870911
return a^a>>>6},
pK(a){a=a+((a&67108863)<<3)&536870911
a^=a>>>11
return a+((a&16383)<<15)&536870911},
bQ(a,b,c){return a},
yt(a){var s,r
for(s=$.c5.length,r=0;r<s;++r)if(a===$.c5[r])return!0
return!1},
aK(a,b,c,d){A.aU(b,"start")
if(c!=null){A.aU(c,"end")
if(b>c)A.l(A.aH(b,0,c,"start",null))}return new A.eu(a,b,c,d.h("eu<0>"))},
bV(a,b,c,d){if(t.he.b(a))return new A.ec(a,b,c.h("@<0>").t(d).h("ec<1,2>"))
return new A.ct(a,b,c.h("@<0>").t(d).h("ct<1,2>"))},
xI(a,b,c){var s="takeCount"
A.dA(b,s,t.S)
A.aU(b,s)
if(t.he.b(a))return new A.hb(a,b,c.h("hb<0>"))
return new A.ev(a,b,c.h("ev<0>"))},
zN(a,b,c){var s="count"
if(t.he.b(a)){A.dA(b,s,t.S)
A.aU(b,s)
return new A.f3(a,b,c.h("f3<0>"))}A.dA(b,s,t.S)
A.aU(b,s)
return new A.dc(a,b,c.h("dc<0>"))},
Z(a,b,c){return new A.eb(a,b,c.h("eb<0>"))},
E(){return new A.cy("No element")},
xp(){return new A.cy("Too many elements")},
zi(){return new A.cy("Too few elements")},
kx(a,b,c,d,e){if(c-b<=32)A.Ex(a,b,c,d,e)
else A.Ew(a,b,c,d,e)},
Ex(a,b,c,d,e){var s,r,q,p,o,n
for(s=b+1,r=J.X(a);s<=c;++s){q=r.i(a,s)
p=s
for(;;){if(p>b){o=d.$2(r.i(a,p-1),q)
if(typeof o!=="number")return o.bd()
o=o>0}else o=!1
if(!o)break
n=p-1
r.m(a,p,r.i(a,n))
p=n}r.m(a,p,q)}},
Ew(a3,a4,a5,a6,a7){var s,r,q,p,o,n,m,l,k,j=B.c.I(a5-a4+1,6),i=a4+j,h=a5-j,g=B.c.I(a4+a5,2),f=g-j,e=g+j,d=J.X(a3),c=d.i(a3,i),b=d.i(a3,f),a=d.i(a3,g),a0=d.i(a3,e),a1=d.i(a3,h),a2=a6.$2(c,b)
if(typeof a2!=="number")return a2.bd()
if(a2>0){s=b
b=c
c=s}a2=a6.$2(a0,a1)
if(typeof a2!=="number")return a2.bd()
if(a2>0){s=a1
a1=a0
a0=s}a2=a6.$2(c,a)
if(typeof a2!=="number")return a2.bd()
if(a2>0){s=a
a=c
c=s}a2=a6.$2(b,a)
if(typeof a2!=="number")return a2.bd()
if(a2>0){s=a
a=b
b=s}a2=a6.$2(c,a0)
if(typeof a2!=="number")return a2.bd()
if(a2>0){s=a0
a0=c
c=s}a2=a6.$2(a,a0)
if(typeof a2!=="number")return a2.bd()
if(a2>0){s=a0
a0=a
a=s}a2=a6.$2(b,a1)
if(typeof a2!=="number")return a2.bd()
if(a2>0){s=a1
a1=b
b=s}a2=a6.$2(b,a)
if(typeof a2!=="number")return a2.bd()
if(a2>0){s=a
a=b
b=s}a2=a6.$2(a0,a1)
if(typeof a2!=="number")return a2.bd()
if(a2>0){s=a1
a1=a0
a0=s}d.m(a3,i,c)
d.m(a3,g,a)
d.m(a3,h,a1)
d.m(a3,f,d.i(a3,a4))
d.m(a3,e,d.i(a3,a5))
r=a4+1
q=a5-1
p=J.H(a6.$2(b,a0),0)
if(p)for(o=r;o<=q;++o){n=d.i(a3,o)
m=a6.$2(n,b)
if(m===0)continue
if(m<0){if(o!==r){d.m(a3,o,d.i(a3,r))
d.m(a3,r,n)}++r}else for(;;){m=a6.$2(d.i(a3,q),b)
if(m>0){--q
continue}else{l=q-1
if(m<0){d.m(a3,o,d.i(a3,r))
k=r+1
d.m(a3,r,d.i(a3,q))
d.m(a3,q,n)
q=l
r=k
break}else{d.m(a3,o,d.i(a3,q))
d.m(a3,q,n)
q=l
break}}}}else for(o=r;o<=q;++o){n=d.i(a3,o)
if(a6.$2(n,b)<0){if(o!==r){d.m(a3,o,d.i(a3,r))
d.m(a3,r,n)}++r}else if(a6.$2(n,a0)>0)for(;;)if(a6.$2(d.i(a3,q),a0)>0){--q
if(q<o)break
continue}else{l=q-1
if(a6.$2(d.i(a3,q),b)<0){d.m(a3,o,d.i(a3,r))
k=r+1
d.m(a3,r,d.i(a3,q))
d.m(a3,q,n)
r=k}else{d.m(a3,o,d.i(a3,q))
d.m(a3,q,n)}q=l
break}}a2=r-1
d.m(a3,a4,d.i(a3,a2))
d.m(a3,a2,b)
a2=q+1
d.m(a3,a5,d.i(a3,a2))
d.m(a3,a2,a0)
A.kx(a3,a4,r-2,a6,a7)
A.kx(a3,q+2,a5,a6,a7)
if(p)return
if(r<i&&q>h){while(J.H(a6.$2(d.i(a3,r),b),0))++r
while(J.H(a6.$2(d.i(a3,q),a0),0))--q
for(o=r;o<=q;++o){n=d.i(a3,o)
if(a6.$2(n,b)===0){if(o!==r){d.m(a3,o,d.i(a3,r))
d.m(a3,r,n)}++r}else if(a6.$2(n,a0)===0)for(;;)if(a6.$2(d.i(a3,q),a0)===0){--q
if(q<o)break
continue}else{l=q-1
if(a6.$2(d.i(a3,q),b)<0){d.m(a3,o,d.i(a3,r))
k=r+1
d.m(a3,r,d.i(a3,q))
d.m(a3,q,n)
r=k}else{d.m(a3,o,d.i(a3,q))
d.m(a3,q,n)}q=l
break}}A.kx(a3,r,q,a6,a7)}else A.kx(a3,r,q,a6,a7)},
ig:function ig(a){this.a=0
this.b=a},
ce:function ce(a){this.a=0
this.b=a},
dT:function dT(){},
h7:function h7(a,b){this.a=a
this.$ti=b},
e6:function e6(a,b){this.a=a
this.$ti=b},
ii:function ii(a,b){this.a=a
this.$ti=b},
id:function id(){},
rV:function rV(a,b){this.a=a
this.b=b},
bR:function bR(a,b){this.a=a
this.$ti=b},
e7:function e7(a,b){this.a=a
this.$ti=b},
n2:function n2(a,b){this.a=a
this.b=b},
n4:function n4(a,b){this.a=a
this.b=b},
n3:function n3(a,b){this.a=a
this.b=b},
n1:function n1(a){this.a=a},
dG:function dG(a){this.a=a},
bM:function bM(a){this.a=a},
wI:function wI(){},
pc:function pc(){},
I:function I(){},
S:function S(){},
eu:function eu(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.$ti=d},
Q:function Q(a,b,c){var _=this
_.a=a
_.b=b
_.c=0
_.d=null
_.$ti=c},
ct:function ct(a,b,c){this.a=a
this.b=b
this.$ti=c},
ec:function ec(a,b,c){this.a=a
this.b=b
this.$ti=c},
hw:function hw(a,b,c){var _=this
_.a=null
_.b=a
_.c=b
_.$ti=c},
ai:function ai(a,b,c){this.a=a
this.b=b
this.$ti=c},
a6:function a6(a,b,c){this.a=a
this.b=b
this.$ti=c},
bZ:function bZ(a,b,c){this.a=a
this.b=b
this.$ti=c},
ee:function ee(a,b,c){this.a=a
this.b=b
this.$ti=c},
he:function he(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=null
_.$ti=d},
ev:function ev(a,b,c){this.a=a
this.b=b
this.$ti=c},
hb:function hb(a,b,c){this.a=a
this.b=b
this.$ti=c},
hV:function hV(a,b,c){this.a=a
this.b=b
this.$ti=c},
dc:function dc(a,b,c){this.a=a
this.b=b
this.$ti=c},
f3:function f3(a,b,c){this.a=a
this.b=b
this.$ti=c},
hR:function hR(a,b,c){this.a=a
this.b=b
this.$ti=c},
d1:function d1(a){this.$ti=a},
hc:function hc(a){this.$ti=a},
i0:function i0(a,b){this.a=a
this.$ti=b},
i1:function i1(a,b){this.a=a
this.$ti=b},
d4:function d4(a,b,c){this.a=a
this.b=b
this.$ti=c},
eb:function eb(a,b,c){this.a=a
this.b=b
this.$ti=c},
y:function y(a,b,c){var _=this
_.a=a
_.b=b
_.c=-1
_.$ti=c},
aO:function aO(){},
bP:function bP(){},
fp:function fp(){},
bY:function bY(a,b){this.a=a
this.$ti=b},
hU:function hU(a){this.a=a},
j1:function j1(){},
xm(){throw A.e(A.aF("Cannot modify unmodifiable Map"))},
DA(){throw A.e(A.aF("Cannot modify constant Set"))},
BR(a){var s=A.BQ(a)
if(s!=null)return s
return"minified:"+a},
J6(a,b){var s
if(b!=null){s=b.x
if(s!=null)return s}return t.Eh.b(a)},
B(a){var s
if(typeof a=="string")return a
if(typeof a=="number"){if(a!==0)return""+a}else if(!0===a)return"true"
else if(!1===a)return"false"
else if(a==null)return"null"
s=J.cH(a)
return s},
fg(a){var s,r=$.zE
if(r==null)r=$.zE=Symbol("identityHashCode")
s=a[r]
if(s==null){s=Math.random()*0x3fffffff|0
a[r]=s}return s},
ep(a,b){var s,r,q,p,o,n=null,m=/^\s*[+-]?((0x[a-f0-9]+)|(\d+)|([a-z0-9]+))\s*$/i.exec(a)
if(m==null)return n
if(3>=m.length)return A.a(m,3)
s=m[3]
if(b==null){if(s!=null)return parseInt(a,10)
if(m[2]!=null)return parseInt(a,16)
return n}if(b<2||b>36)throw A.e(A.aH(b,2,36,"radix",n))
if(b===10&&s!=null)return parseInt(a,10)
if(b<10||s==null){r=b<=10?47+b:86+b
q=m[1]
for(p=q.length,o=0;o<p;++o)if((q.charCodeAt(o)|32)>r)return n}return parseInt(a,b)},
zF(a){var s,r
if(!/^\s*[+-]?(?:Infinity|NaN|(?:\.\d+|\d+(?:\.\d*)?)(?:[eE][+-]?\d+)?)\s*$/.test(a))return null
s=parseFloat(a)
if(isNaN(s)){r=B.b.Z(a)
if(r==="NaN"||r==="+NaN"||r==="-NaN")return s
return null}return s},
km(a){var s,r,q,p
if(a instanceof A.A)return A.bK(A.aA(a),null)
s=J.eO(a)
if(s===B.cJ||s===B.cM||t.qF.b(a)){r=B.aq(a)
if(r!=="Object"&&r!=="")return r
q=a.constructor
if(typeof q=="function"){p=q.name
if(typeof p=="string"&&p!=="Object"&&p!=="")return p}}return A.bK(A.aA(a),null)},
zG(a){var s,r,q
if(a==null||typeof a=="number"||A.uB(a))return J.cH(a)
if(typeof a=="string")return JSON.stringify(a)
if(a instanceof A.bC)return a.p(0)
if(a instanceof A.ad)return a.is(!0)
s=$.CN()
for(r=0;r<1;++r){q=s[r].q2(a)
if(q!=null)return q}return"Instance of '"+A.km(a)+"'"},
Ee(){return Date.now()},
En(){var s,r
if($.oZ!==0)return
$.oZ=1000
if(typeof window=="undefined")return
s=window
if(s==null)return
if(!!s.dartUseDateNowForTicks)return
r=s.performance
if(r==null)return
if(typeof r.now!="function")return
$.oZ=1e6
$.kn=new A.oY(r)},
Ed(){if(!!self.location)return self.location.href
return null},
zD(a){var s,r,q,p,o=a.length
if(o<=500)return String.fromCharCode.apply(null,a)
for(s="",r=0;r<o;r=q){q=r+500
p=q<o?q:o
s+=String.fromCharCode.apply(null,a.slice(r,p))}return s},
Eo(a){var s,r,q,p=A.d([],t.t)
for(s=a.length,r=0;r<a.length;a.length===s||(0,A.o)(a),++r){q=a[r]
if(!A.dZ(q))throw A.e(A.e0(q))
if(q<=65535)B.a.j(p,q)
else if(q<=1114111){B.a.j(p,55296+(B.c.K(q-65536,10)&1023))
B.a.j(p,56320+(q&1023))}else throw A.e(A.e0(q))}return A.zD(p)},
zH(a){var s,r,q
for(s=a.length,r=0;r<s;++r){q=a[r]
if(!A.dZ(q))throw A.e(A.e0(q))
if(q<0)throw A.e(A.e0(q))
if(q>65535)return A.Eo(a)}return A.zD(a)},
Ep(a,b,c){var s,r,q,p
if(c<=500&&b===0&&c===a.length)return String.fromCharCode.apply(null,a)
for(s=b,r="";s<c;s=q){q=s+500
p=q<c?q:c
r+=String.fromCharCode.apply(null,a.subarray(s,p))}return r},
a7(a){var s
if(0<=a){if(a<=65535)return String.fromCharCode(a)
if(a<=1114111){s=a-65536
return String.fromCharCode((B.c.K(s,10)|55296)>>>0,s&1023|56320)}}throw A.e(A.aH(a,0,1114111,null,null))},
Eq(a,b,c,d,e,f,g,h,i){var s,r,q,p=b-1
if(a<100){a+=400
p-=4800}s=B.c.B(h,1000)
r=new Date(a,p,c,d,e,f,g+B.c.I(h-s,1000)).valueOf()
q=!0
if(!isNaN(r))if(!(r<-864e13))if(!(r>864e13))q=r===864e13&&s!==0
if(q)return null
return r},
ff(a){if(a.date===void 0)a.date=new Date(a.a)
return a.date},
Em(a){var s=A.ff(a).getFullYear()+0
return s},
Ek(a){var s=A.ff(a).getMonth()+1
return s},
Eg(a){var s=A.ff(a).getDate()+0
return s},
Eh(a){var s=A.ff(a).getHours()+0
return s},
Ej(a){var s=A.ff(a).getMinutes()+0
return s},
El(a){var s=A.ff(a).getSeconds()+0
return s},
Ei(a){var s=A.ff(a).getMilliseconds()+0
return s},
Ef(a){var s=a.$thrownJsError
if(s==null)return null
return A.bi(s)},
xC(a,b){var s
if(a.$thrownJsError==null){s=new Error()
A.aW(a,s)
a.$thrownJsError=s
s.stack=b.p(0)}},
ab(a){throw A.e(A.e0(a))},
a(a,b){if(a==null)J.L(a)
throw A.e(A.j9(a,b))},
j9(a,b){var s,r="index"
if(!A.dZ(b))return new A.co(!0,b,r,null)
s=A.q(J.L(a))
if(b<0||b>=s)return A.jL(b,s,a,null,r)
return A.ko(b,r)},
It(a,b,c){if(a<0||a>c)return A.aH(a,0,c,"start",null)
if(b!=null)if(b<a||b>c)return A.aH(b,a,c,"end",null)
return new A.co(!0,b,"end",null)},
e0(a){return new A.co(!0,a,null,null)},
Bj(a){return a},
e(a){return A.aW(a,new Error())},
aW(a,b){var s
if(a==null)a=new A.de()
b.dartException=a
s=A.JF
if("defineProperty" in Object){Object.defineProperty(b,"message",{get:s})
b.name=""}else b.toString=s
return b},
JF(){return J.cH(this.dartException)},
l(a,b){throw A.aW(a,b==null?new Error():b)},
f(a,b,c){var s
if(b==null)b=0
if(c==null)c=0
s=Error()
A.l(A.Gi(a,b,c),s)},
Gi(a,b,c){var s,r,q,p,o,n,m,l,k
if(typeof b=="string")s=b
else{r="[]=;add;removeWhere;retainWhere;removeRange;setRange;setInt8;setInt16;setInt32;setUint8;setUint16;setUint32;setFloat32;setFloat64".split(";")
q=r.length
p=b
if(p>q){c=p/q|0
p%=q}s=r[p]}o=typeof c=="string"?c:"modify;remove from;add to".split(";")[c]
n=t.j.b(a)?"list":"ByteData"
m=a.$flags|0
l="a "
if((m&4)!==0)k="constant "
else if((m&2)!==0){k="unmodifiable "
l="an "}else k=(m&1)!==0?"fixed-length ":""
return new A.hY("'"+s+"': Cannot "+o+" "+l+k+n)},
o(a){throw A.e(A.av(a))},
df(a){var s,r,q,p,o,n
a=A.yw(a.replace(String({}),"$receiver$"))
s=a.match(/\\\$[a-zA-Z]+\\\$/g)
if(s==null)s=A.d([],t.s)
r=s.indexOf("\\$arguments\\$")
q=s.indexOf("\\$argumentsExpr\\$")
p=s.indexOf("\\$expr\\$")
o=s.indexOf("\\$method\\$")
n=s.indexOf("\\$receiver\\$")
return new A.ql(a.replace(new RegExp("\\\\\\$arguments\\\\\\$","g"),"((?:x|[^x])*)").replace(new RegExp("\\\\\\$argumentsExpr\\\\\\$","g"),"((?:x|[^x])*)").replace(new RegExp("\\\\\\$expr\\\\\\$","g"),"((?:x|[^x])*)").replace(new RegExp("\\\\\\$method\\\\\\$","g"),"((?:x|[^x])*)").replace(new RegExp("\\\\\\$receiver\\\\\\$","g"),"((?:x|[^x])*)"),r,q,p,o,n)},
qm(a){return function($expr$){var $argumentsExpr$="$arguments$"
try{$expr$.$method$($argumentsExpr$)}catch(s){return s.message}}(a)},
zU(a){return function($expr$){try{$expr$.$method$}catch(s){return s.message}}(a)},
xt(a,b){var s=b==null,r=s?null:b.method
return new A.jS(a,r,s?null:b.receiver)},
au(a){var s
if(a==null)return new A.oG(a)
if(a instanceof A.hd){s=a.a
return A.e5(a,s==null?A.bJ(s):s)}if(typeof a!=="object")return a
if("dartException" in a)return A.e5(a,a.dartException)
return A.HU(a)},
e5(a,b){if(t.yt.b(b))if(b.$thrownJsError==null)b.$thrownJsError=a
return b},
HU(a){var s,r,q,p,o,n,m,l,k,j,i,h,g
if(!("message" in a))return a
s=a.message
if("number" in a&&typeof a.number=="number"){r=a.number
q=r&65535
if((B.c.K(r,16)&8191)===10)switch(q){case 438:return A.e5(a,A.xt(A.B(s)+" (Error "+q+")",null))
case 445:case 5007:A.B(s)
return A.e5(a,new A.hF())}}if(a instanceof TypeError){p=$.Cc()
o=$.Cd()
n=$.Ce()
m=$.Cf()
l=$.Ci()
k=$.Cj()
j=$.Ch()
$.Cg()
i=$.Cl()
h=$.Ck()
g=p.bs(s)
if(g!=null)return A.e5(a,A.xt(A.n(s),g))
else{g=o.bs(s)
if(g!=null){g.method="call"
return A.e5(a,A.xt(A.n(s),g))}else if(n.bs(s)!=null||m.bs(s)!=null||l.bs(s)!=null||k.bs(s)!=null||j.bs(s)!=null||m.bs(s)!=null||i.bs(s)!=null||h.bs(s)!=null){A.n(s)
return A.e5(a,new A.hF())}}return A.e5(a,new A.kJ(typeof s=="string"?s:""))}if(a instanceof RangeError){if(typeof s=="string"&&s.indexOf("call stack")!==-1)return new A.hT()
s=function(b){try{return String(b)}catch(f){}return null}(a)
return A.e5(a,new A.co(!1,null,null,typeof s=="string"?s.replace(/^RangeError:\s*/,""):s))}if(typeof InternalError=="function"&&a instanceof InternalError)if(typeof s=="string"&&s==="too much recursion")return new A.hT()
return a},
bi(a){var s
if(a instanceof A.hd)return a.b
if(a==null)return new A.iT(a)
s=a.$cachedTrace
if(s!=null)return s
s=new A.iT(a)
if(typeof a==="object")a.$cachedTrace=s
return s},
e4(a){if(a==null)return J.bB(a)
if(typeof a=="object")return A.fg(a)
return J.bB(a)},
Ih(a){if(typeof a=="number")return B.m.gO(a)
if(a instanceof A.lN)return A.fg(a)
if(a instanceof A.ad)return a.gO(a)
if(a instanceof A.hU)return a.gO(0)
return A.e4(a)},
Br(a,b){var s,r,q,p=a.length
for(s=0;s<p;s=q){r=s+1
q=r+1
b.m(0,a[s],a[r])}return b},
II(a,b){var s,r=a.length
for(s=0;s<r;++s)b.j(0,a[s])
return b},
GF(a,b,c,d,e,f){t.BO.a(a)
switch(A.q(b)){case 0:return a.$0()
case 1:return a.$1(c)
case 2:return a.$2(c,d)
case 3:return a.$3(c,d,e)
case 4:return a.$4(c,d,e,f)}throw A.e(new A.t6("Unsupported number of arguments for wrapped closure"))},
fS(a,b){var s=a.$identity
if(!!s)return s
s=A.Ij(a,b)
a.$identity=s
return s},
Ij(a,b){var s
switch(b){case 0:s=a.$0
break
case 1:s=a.$1
break
case 2:s=a.$2
break
case 3:s=a.$3
break
case 4:s=a.$4
break
default:s=null}if(s!=null)return s.bind(a)
return function(c,d,e){return function(f,g,h,i){return e(c,d,f,g,h,i)}}(a,b,A.GF)},
Dz(a2){var s,r,q,p,o,n,m,l,k,j,i=a2.co,h=a2.iS,g=a2.iI,f=a2.nDA,e=a2.aI,d=a2.fs,c=a2.cs,b=d[0],a=c[0],a0=i[b],a1=a2.fT
a1.toString
s=h?Object.create(new A.ky().constructor.prototype):Object.create(new A.eY(null,null).constructor.prototype)
s.$initialize=s.constructor
r=h?function static_tear_off(){this.$initialize()}:function tear_off(a3,a4){this.$initialize(a3,a4)}
s.constructor=r
r.prototype=s
s.$_name=b
s.$_target=a0
q=!h
if(q)p=A.z8(b,a0,g,f)
else{s.$static_name=b
p=a0}s.$S=A.Dv(a1,h,g)
s[a]=p
for(o=p,n=1;n<d.length;++n){m=d[n]
if(typeof m=="string"){l=i[m]
k=m
m=l}else k=""
j=c[n]
if(j!=null){if(q)m=A.z8(k,m,g,f)
s[j]=m}if(n===e)o=m}s.$C=o
s.$R=a2.rC
s.$D=a2.dV
return r},
Dv(a,b,c){if(typeof a=="number")return a
if(typeof a=="string"){if(b)throw A.e("Cannot compute signature for static tearoff.")
return function(d,e){return function(){return e(this,d)}}(a,A.Ds)}throw A.e("Error in functionType of tearoff")},
Dw(a,b,c,d){var s=A.z5
switch(b?-1:a){case 0:return function(e,f){return function(){return f(this)[e]()}}(c,s)
case 1:return function(e,f){return function(g){return f(this)[e](g)}}(c,s)
case 2:return function(e,f){return function(g,h){return f(this)[e](g,h)}}(c,s)
case 3:return function(e,f){return function(g,h,i){return f(this)[e](g,h,i)}}(c,s)
case 4:return function(e,f){return function(g,h,i,j){return f(this)[e](g,h,i,j)}}(c,s)
case 5:return function(e,f){return function(g,h,i,j,k){return f(this)[e](g,h,i,j,k)}}(c,s)
default:return function(e,f){return function(){return e.apply(f(this),arguments)}}(d,s)}},
z8(a,b,c,d){if(c)return A.Dy(a,b,d)
return A.Dw(b.length,d,a,b)},
Dx(a,b,c,d){var s=A.z5,r=A.Dt
switch(b?-1:a){case 0:throw A.e(new A.ku("Intercepted function with no arguments."))
case 1:return function(e,f,g){return function(){return f(this)[e](g(this))}}(c,r,s)
case 2:return function(e,f,g){return function(h){return f(this)[e](g(this),h)}}(c,r,s)
case 3:return function(e,f,g){return function(h,i){return f(this)[e](g(this),h,i)}}(c,r,s)
case 4:return function(e,f,g){return function(h,i,j){return f(this)[e](g(this),h,i,j)}}(c,r,s)
case 5:return function(e,f,g){return function(h,i,j,k){return f(this)[e](g(this),h,i,j,k)}}(c,r,s)
case 6:return function(e,f,g){return function(h,i,j,k,l){return f(this)[e](g(this),h,i,j,k,l)}}(c,r,s)
default:return function(e,f,g){return function(){var q=[g(this)]
Array.prototype.push.apply(q,arguments)
return e.apply(f(this),q)}}(d,r,s)}},
Dy(a,b,c){var s,r
if($.z3==null)$.z3=A.z2("interceptor")
if($.z4==null)$.z4=A.z2("receiver")
s=b.length
r=A.Dx(s,c,a,b)
return r},
yj(a){return A.Dz(a)},
Ds(a,b){return A.iY(v.typeUniverse,A.aA(a.a),b)},
z5(a){return a.a},
Dt(a){return a.b},
z2(a){var s,r,q,p=new A.eY("receiver","interceptor"),o=Object.getOwnPropertyNames(p)
o.$flags=1
s=o
for(o=s.length,r=0;r<o;++r){q=s[r]
if(p[q]===a)return q}throw A.e(A.aY("Field name "+a+" not found.",null))},
vV(a){return v.getIsolateTag(a)},
Lf(a,b,c){Object.defineProperty(a,b,{value:c,enumerable:false,writable:true,configurable:true})},
Jc(a){var s,r,q,p,o,n=A.n($.Bw.$1(a)),m=$.vJ[n]
if(m!=null){Object.defineProperty(a,v.dispatchPropertyName,{value:m,enumerable:false,writable:true,configurable:true})
return m.i}s=$.ws[n]
if(s!=null)return s
r=v.interceptorsByTag[n]
if(r==null){q=A.b6($.Bf.$2(a,n))
if(q!=null){m=$.vJ[q]
if(m!=null){Object.defineProperty(a,v.dispatchPropertyName,{value:m,enumerable:false,writable:true,configurable:true})
return m.i}s=$.ws[q]
if(s!=null)return s
r=v.interceptorsByTag[q]
n=q}}if(r==null)return null
s=r.prototype
p=n[0]
if(p==="!"){m=A.wE(s)
$.vJ[n]=m
Object.defineProperty(a,v.dispatchPropertyName,{value:m,enumerable:false,writable:true,configurable:true})
return m.i}if(p==="~"){$.ws[n]=s
return s}if(p==="-"){o=A.wE(s)
Object.defineProperty(Object.getPrototypeOf(a),v.dispatchPropertyName,{value:o,enumerable:false,writable:true,configurable:true})
return o.i}if(p==="+")return A.BG(a,s)
if(p==="*")throw A.e(A.zW(n))
if(v.leafTags[n]===true){o=A.wE(s)
Object.defineProperty(Object.getPrototypeOf(a),v.dispatchPropertyName,{value:o,enumerable:false,writable:true,configurable:true})
return o.i}else return A.BG(a,s)},
BG(a,b){var s=Object.getPrototypeOf(a)
Object.defineProperty(s,v.dispatchPropertyName,{value:J.yv(b,s,null,null),enumerable:false,writable:true,configurable:true})
return b},
wE(a){return J.yv(a,!1,null,!!a.$ibU)},
Je(a,b,c){var s=b.prototype
if(v.leafTags[a]===true)return A.wE(s)
else return J.yv(s,c,null,null)},
J1(){if(!0===$.yr)return
$.yr=!0
A.J2()},
J2(){var s,r,q,p,o,n,m,l
$.vJ=Object.create(null)
$.ws=Object.create(null)
A.J0()
s=v.interceptorsByTag
r=Object.getOwnPropertyNames(s)
if(typeof window!="undefined"){window
q=function(){}
for(p=0;p<r.length;++p){o=r[p]
n=$.BI.$1(o)
if(n!=null){m=A.Je(o,s[o],n)
if(m!=null){Object.defineProperty(n,v.dispatchPropertyName,{value:m,enumerable:false,writable:true,configurable:true})
q.prototype=n}}}}for(p=0;p<r.length;++p){o=r[p]
if(/^[A-Za-z_]/.test(o)){l=s[o]
s["!"+o]=l
s["~"+o]=l
s["-"+o]=l
s["+"+o]=l
s["*"+o]=l}}},
J0(){var s,r,q,p,o,n,m=B.bU()
m=A.fR(B.bV,A.fR(B.bW,A.fR(B.ar,A.fR(B.ar,A.fR(B.bX,A.fR(B.bY,A.fR(B.bZ(B.aq),m)))))))
if(typeof dartNativeDispatchHooksTransformer!="undefined"){s=dartNativeDispatchHooksTransformer
if(typeof s=="function")s=[s]
if(Array.isArray(s))for(r=0;r<s.length;++r){q=s[r]
if(typeof q=="function")m=q(m)||m}}p=m.getTag
o=m.getUnknownTag
n=m.prototypeForTag
$.Bw=new A.wp(p)
$.Bf=new A.wq(o)
$.BI=new A.wr(n)},
fR(a,b){return a(b)||b},
Fm(a,b){var s,r
for(s=0;s<a.length;++s){r=a[s]
if(!(s<b.length))return A.a(b,s)
if(!J.H(r,b[s]))return!1}return!0},
Ip(a,b){var s=b.length,r=v.rttc[""+s+";"+a]
if(r==null)return null
if(s===0)return r
if(s===r.length)return r.apply(null,b)
return r(b)},
xq(a,b,c,d,e,f){var s=b?"m":"",r=c?"":"i",q=d?"u":"",p=e?"s":"",o=function(g,h){try{return new RegExp(g,h)}catch(n){return n}}(a,s+r+q+p+f)
if(o instanceof RegExp)return o
throw A.e(A.O("Illegal RegExp pattern ("+String(o)+")",a,null))},
Jx(a,b,c){var s
if(typeof b=="string")return a.indexOf(b,c)>=0
else if(b instanceof A.d5){s=B.b.L(a,c)
return b.b.test(s)}else return!J.xa(b,B.b.L(a,c)).gW(0)},
ym(a){if(a.indexOf("$",0)>=0)return a.replace(/\$/g,"$$$$")
return a},
JB(a,b,c,d){var s=b.hE(a,d)
if(s==null)return a
return A.yx(a,s.b.index,s.gbS(),c)},
yw(a){if(/[[\]{}()*+?.\\^$|]/.test(a))return a.replace(/[[\]{}()*+?.\\^$|]/g,"\\$&")
return a},
Y(a,b,c){var s
if(typeof b=="string")return A.Jz(a,b,c)
if(b instanceof A.d5){s=b.gi0()
s.lastIndex=0
return a.replace(s,A.ym(c))}return A.Jy(a,b,c)},
Jy(a,b,c){var s,r,q,p
for(s=J.xa(b,a),s=s.gu(s),r=0,q="";s.k();){p=s.gn()
q=q+a.substring(r,p.gcM())+c
r=p.gbS()}s=q+a.substring(r)
return s.charCodeAt(0)==0?s:s},
Jz(a,b,c){var s,r,q
if(b===""){if(a==="")return c
s=a.length
for(r=c,q=0;q<s;++q)r=r+a[q]+c
return r.charCodeAt(0)==0?r:r}if(a.indexOf(b,0)<0)return a
if(a.length<500||c.indexOf("$",0)>=0)return a.split(b).join(c)
return a.replace(new RegExp(A.yw(b),"g"),A.ym(c))},
GZ(a){var s=a.i(0,0)
s.toString
return s},
B7(a){return a},
cT(a,b,c,d){var s,r,q,p,o,n,m
if(c==null)c=A.GT()
for(s=b.am(0,a),s=new A.b_(s.a,s.b,s.c),r=t.F,q=0,p="";s.k();){o=s.d
if(o==null)o=r.a(o)
n=o.b
m=n.index
p=p+A.B(A.B7(B.b.v(a,q,m)))+A.B(c.$1(o))
q=m+n[0].length}s=p+A.B(A.B7(B.b.L(a,q)))
return s.charCodeAt(0)==0?s:s},
fX(a,b,c,d){var s,r,q,p
if(typeof b=="string"){s=a.indexOf(b,d)
if(s<0)return a
return A.yx(a,s,s+b.length,c)}if(b instanceof A.d5)return d===0?a.replace(b.b,A.ym(c)):A.JB(a,b,c,d)
r=J.D2(b,a,d)
q=r.gu(r)
if(!q.k())return a
p=q.gn()
return B.b.bo(a,p.gcM(),p.gbS(),c)},
JA(a,b,c,d){var s,r,q=b.cY(0,a,d),p=new A.b_(q.a,q.b,q.c)
if(!p.k())return a
s=p.d
if(s==null)s=t.F.a(s)
r=A.B(c.$1(s))
return B.b.bo(a,s.b.index,s.gbS(),r)},
yx(a,b,c,d){return a.substring(0,b)+d+a.substring(c)},
m:function m(a,b){this.a=a
this.b=b},
fC:function fC(a,b){this.a=a
this.b=b},
iD:function iD(a,b){this.a=a
this.b=b},
fD:function fD(a,b){this.a=a
this.b=b},
eF:function eF(a,b){this.a=a
this.b=b},
iE:function iE(a,b){this.a=a
this.b=b},
fE:function fE(a,b){this.a=a
this.b=b},
iF:function iF(a,b){this.a=a
this.b=b},
iG:function iG(a,b){this.a=a
this.b=b},
fF:function fF(a,b){this.a=a
this.b=b},
fG:function fG(a,b){this.a=a
this.b=b},
fH:function fH(a,b){this.a=a
this.b=b},
dV:function dV(a,b){this.a=a
this.b=b},
iH:function iH(a,b){this.a=a
this.b=b},
iI:function iI(a,b){this.a=a
this.b=b},
iJ:function iJ(a,b){this.a=a
this.b=b},
aD:function aD(a,b,c){this.a=a
this.b=b
this.c=c},
iK:function iK(a,b,c){this.a=a
this.b=b
this.c=c},
iL:function iL(a,b,c){this.a=a
this.b=b
this.c=c},
cD:function cD(a,b,c){this.a=a
this.b=b
this.c=c},
iM:function iM(a,b,c){this.a=a
this.b=b
this.c=c},
fI:function fI(a,b,c){this.a=a
this.b=b
this.c=c},
iN:function iN(a,b,c){this.a=a
this.b=b
this.c=c},
eG:function eG(a){this.a=a},
iO:function iO(a){this.a=a},
iP:function iP(a){this.a=a},
iQ:function iQ(a){this.a=a},
eH:function eH(a){this.a=a},
iR:function iR(a){this.a=a},
iS:function iS(a){this.a=a},
f1:function f1(){},
n6:function n6(a,b,c){this.a=a
this.b=b
this.c=c},
a8:function a8(a,b,c){this.a=a
this.b=b
this.$ti=c},
eC:function eC(a,b){this.a=a
this.$ti=b},
dq:function dq(a,b,c){var _=this
_.a=a
_.b=b
_.c=0
_.d=null
_.$ti=c},
b8:function b8(a,b){this.a=a
this.$ti=b},
f2:function f2(){},
ah:function ah(a,b,c){this.a=a
this.b=b
this.$ti=c},
d3:function d3(a,b){this.a=a
this.$ti=b},
jO:function jO(){},
dE:function dE(a,b){this.a=a
this.$ti=b},
oY:function oY(a){this.a=a},
hK:function hK(){},
ql:function ql(a,b,c,d,e,f){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f},
hF:function hF(){},
jS:function jS(a,b,c){this.a=a
this.b=b
this.c=c},
kJ:function kJ(a){this.a=a},
oG:function oG(a){this.a=a},
hd:function hd(a,b){this.a=a
this.b=b},
iT:function iT(a){this.a=a
this.b=null},
bC:function bC(){},
jt:function jt(){},
ju:function ju(){},
kD:function kD(){},
ky:function ky(){},
eY:function eY(a,b){this.a=a
this.b=b},
ku:function ku(a){this.a=a},
bN:function bN(a){var _=this
_.a=0
_.f=_.e=_.d=_.c=_.b=null
_.r=0
_.$ti=a},
nX:function nX(a){this.a=a},
oc:function oc(a,b){var _=this
_.a=a
_.b=b
_.d=_.c=null},
b2:function b2(a,b){this.a=a
this.$ti=b},
ej:function ej(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=null
_.$ti=d},
cs:function cs(a,b){this.a=a
this.$ti=b},
d9:function d9(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=null
_.$ti=d},
aG:function aG(a,b){this.a=a
this.$ti=b},
d8:function d8(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=null
_.$ti=d},
hn:function hn(a){var _=this
_.a=0
_.f=_.e=_.d=_.c=_.b=null
_.r=0
_.$ti=a},
ei:function ei(a){var _=this
_.a=0
_.f=_.e=_.d=_.c=_.b=null
_.r=0
_.$ti=a},
wp:function wp(a){this.a=a},
wq:function wq(a){this.a=a},
wr:function wr(a){this.a=a},
ad:function ad(){},
b3:function b3(){},
cg:function cg(){},
ch:function ch(){},
d5:function d5(a,b){var _=this
_.a=a
_.b=b
_.e=_.d=_.c=null},
fB:function fB(a){this.b=a},
ln:function ln(a,b,c){this.a=a
this.b=b
this.c=c},
b_:function b_(a,b,c){var _=this
_.a=a
_.b=b
_.c=c
_.d=null},
fn:function fn(a,b){this.a=a
this.c=b},
lJ:function lJ(a,b,c){this.a=a
this.b=b
this.c=c},
lK:function lK(a,b,c){var _=this
_.a=a
_.b=b
_.c=c
_.d=null},
JC(a){throw A.aW(A.zp(a),new Error())},
k(){throw A.aW(A.DT(""),new Error())},
G(){throw A.aW(A.DS(""),new Error())},
bp(){throw A.aW(A.zp(""),new Error())},
lr(){var s=new A.rW()
return s.b=s},
rW:function rW(){this.b=null},
cF(a,b,c){},
ak(a){var s,r,q
if(t.CP.b(a))return a
s=J.X(a)
r=A.af(s.gl(a),null,!1,t.z)
for(q=0;q<s.gl(a);++q)B.a.m(r,q,s.i(a,q))
return r},
E2(a,b,c){A.cF(a,b,c)
return c==null?new DataView(a,b):new DataView(a,b,c)},
zx(a,b,c){A.cF(a,b,c)
if(c==null)c=B.c.I(a.byteLength-b,4)
return new Float32Array(a,b,c)},
xz(a){return new Int16Array(A.ak(a))},
E3(a){return new Int32Array(a)},
E4(a,b,c){A.cF(a,b,c)
return c==null?new Int8Array(a,b):new Int8Array(a,b,c)},
E5(a){return new Int8Array(a)},
E6(a){return new Uint16Array(A.ak(a))},
E7(a,b,c){A.cF(a,b,c)
if(c==null)c=B.c.I(a.byteLength-b,2)
return new Uint16Array(a,b,c)},
oE(a){return new Uint32Array(A.ak(a))},
E8(a,b,c){A.cF(a,b,c)
if(c==null)c=B.c.I(a.byteLength-b,4)
return new Uint32Array(a,b,c)},
kd(a){return new Uint8Array(a)},
xA(a){return new Uint8Array(A.ak(a))},
E9(a,b,c){A.cF(a,b,c)
return c==null?new Uint8Array(a,b):new Uint8Array(a,b,c)},
ds(a,b,c){if(a>>>0!==a||a>=c)throw A.e(A.j9(b,a))},
cl(a,b,c){var s
if(!(a>>>0!==a))if(b==null)s=a>c
else s=b>>>0!==b||a>b||b>c
else s=!0
if(s)throw A.e(A.It(a,b,c))
if(b==null)return c
return b},
dI:function dI(){},
fe:function fe(){},
hB:function hB(){},
lQ:function lQ(a){this.a=a},
ka:function ka(){},
bs:function bs(){},
dJ:function dJ(){},
bX:function bX(){},
hy:function hy(){},
hz:function hz(){},
kb:function kb(){},
hA:function hA(){},
kc:function kc(){},
hC:function hC(){},
hD:function hD(){},
hE:function hE(){},
dK:function dK(){},
iz:function iz(){},
iA:function iA(){},
iB:function iB(){},
iC:function iC(){},
xF(a,b){var s=b.c
return s==null?b.c=A.iW(a,"aw",[b.x]):s},
zL(a){var s=a.w
if(s===6||s===7)return A.zL(a.x)
return s===11||s===12},
Et(a){return a.as},
fW(a,b){var s,r=b.length
for(s=0;s<r;++s)if(!a[s].b(b[s]))return!1
return!0},
ap(a){return A.tS(v.typeUniverse,a,!1)},
J4(a,b){var s,r,q,p,o
if(a==null)return null
s=b.y
r=a.Q
if(r==null)r=a.Q=new Map()
q=b.as
p=r.get(q)
if(p!=null)return p
o=A.e_(v.typeUniverse,a.x,s,0)
r.set(q,o)
return o},
e_(a1,a2,a3,a4){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0=a2.w
switch(a0){case 5:case 1:case 2:case 3:case 4:return a2
case 6:s=a2.x
r=A.e_(a1,s,a3,a4)
if(r===s)return a2
return A.Al(a1,r,!0)
case 7:s=a2.x
r=A.e_(a1,s,a3,a4)
if(r===s)return a2
return A.Ak(a1,r,!0)
case 8:q=a2.y
p=A.fQ(a1,q,a3,a4)
if(p===q)return a2
return A.iW(a1,a2.x,p)
case 9:o=a2.x
n=A.e_(a1,o,a3,a4)
m=a2.y
l=A.fQ(a1,m,a3,a4)
if(n===o&&l===m)return a2
return A.xZ(a1,n,l)
case 10:k=a2.x
j=a2.y
i=A.fQ(a1,j,a3,a4)
if(i===j)return a2
return A.Am(a1,k,i)
case 11:h=a2.x
g=A.e_(a1,h,a3,a4)
f=a2.y
e=A.HG(a1,f,a3,a4)
if(g===h&&e===f)return a2
return A.Aj(a1,g,e)
case 12:d=a2.y
a4+=d.length
c=A.fQ(a1,d,a3,a4)
o=a2.x
n=A.e_(a1,o,a3,a4)
if(c===d&&n===o)return a2
return A.y_(a1,n,c,!0)
case 13:b=a2.x
if(b<a4)return a2
a=a3[b-a4]
if(a==null)return a2
return a
default:throw A.e(A.jj("Attempted to substitute unexpected RTI kind "+a0))}},
fQ(a,b,c,d){var s,r,q,p,o=b.length,n=A.tY(o)
for(s=!1,r=0;r<o;++r){q=b[r]
p=A.e_(a,q,c,d)
if(p!==q)s=!0
n[r]=p}return s?n:b},
HH(a,b,c,d){var s,r,q,p,o,n,m=b.length,l=A.tY(m)
for(s=!1,r=0;r<m;r+=3){q=b[r]
p=b[r+1]
o=b[r+2]
n=A.e_(a,o,c,d)
if(n!==o)s=!0
l.splice(r,3,q,p,n)}return s?l:b},
HG(a,b,c,d){var s,r=b.a,q=A.fQ(a,r,c,d),p=b.b,o=A.fQ(a,p,c,d),n=b.c,m=A.HH(a,n,c,d)
if(q===r&&o===p&&m===n)return b
s=new A.lw()
s.a=q
s.b=o
s.c=m
return s},
d(a,b){a[v.arrayRti]=b
return a},
vu(a){var s=a.$S
if(s!=null){if(typeof s=="number")return A.IM(s)
return a.$S()}return null},
J3(a,b){var s
if(A.zL(b))if(a instanceof A.bC){s=A.vu(a)
if(s!=null)return s}return A.aA(a)},
aA(a){if(a instanceof A.A)return A.j(a)
if(Array.isArray(a))return A.J(a)
return A.y9(J.eO(a))},
J(a){var s=a[v.arrayRti],r=t.zz
if(s==null)return r
if(s.constructor!==r.constructor)return r
return s},
j(a){var s=a.$ti
return s!=null?s:A.y9(a)},
y9(a){var s=a.constructor,r=s.$ccache
if(r!=null)return r
return A.GD(a,s)},
GD(a,b){var s=a instanceof A.bC?Object.getPrototypeOf(Object.getPrototypeOf(a)).constructor:b,r=A.Fx(v.typeUniverse,s.name)
b.$ccache=r
return r},
IM(a){var s,r=v.types,q=r[a]
if(typeof q=="string"){s=A.tS(v.typeUniverse,q,!1)
r[a]=s
return s}return q},
e3(a){return A.du(A.j(a))},
yp(a){var s=A.vu(a)
return A.du(s==null?A.aA(a):s)},
yh(a){var s
if(a instanceof A.ad)return A.IC(a.$r,a.dF())
s=a instanceof A.bC?A.vu(a):null
if(s!=null)return s
if(t.sg.b(a))return J.Dc(a).a
if(Array.isArray(a))return A.J(a)
return A.aA(a)},
du(a){var s=a.r
return s==null?a.r=new A.lN(a):s},
IC(a,b){var s,r,q=b,p=q.length
if(p===0)return t.ep
if(0>=p)return A.a(q,0)
s=A.iY(v.typeUniverse,A.yh(q[0]),"@<0>")
for(r=1;r<p;++r){if(!(r<q.length))return A.a(q,r)
s=A.Ao(v.typeUniverse,s,A.yh(q[r]))}return A.iY(v.typeUniverse,s,a)},
cG(a){return A.du(A.tS(v.typeUniverse,a,!1))},
GC(a){var s=this
s.b=A.HA(s)
return s.b(a)},
HA(a){var s,r,q,p,o
if(a===t.K)return A.GM
if(A.eQ(a))return A.GQ
s=a.w
if(s===6)return A.Gv
if(s===1)return A.AO
if(s===7)return A.GH
r=A.Hy(a)
if(r!=null)return r
if(s===8){q=a.x
if(a.y.every(A.eQ)){a.f="$i"+q
if(q==="h")return A.GK
if(a===t.q)return A.GJ
return A.GP}}else if(s===10){p=A.Ip(a.x,a.y)
o=p==null?A.AO:p
return o==null?A.bJ(o):o}return A.Gt},
Hy(a){if(a.w===8){if(a===t.S)return A.dZ
if(a===t.i||a===t.E)return A.GL
if(a===t.N)return A.GO
if(a===t.v)return A.uB}return null},
GB(a){var s=this,r=A.Gs
if(A.eQ(s))r=A.FX
else if(s===t.K)r=A.bJ
else if(A.fU(s)){r=A.Gu
if(s===t.lo)r=A.dY
else if(s===t.x)r=A.b6
else if(s===t.k7)r=A.FV
else if(s===t.s7)r=A.y7
else if(s===t.u6)r=A.FW
else if(s===t.uh)r=A.u9}else if(s===t.S)r=A.q
else if(s===t.N)r=A.n
else if(s===t.v)r=A.y6
else if(s===t.E)r=A.eL
else if(s===t.i)r=A.bm
else if(s===t.q)r=A.aa
s.a=r
return s.a(a)},
Gt(a){var s=this
if(a==null)return A.fU(s)
return A.BA(v.typeUniverse,A.J3(a,s),s)},
Gv(a){if(a==null)return!0
return this.x.b(a)},
GP(a){var s,r=this
if(a==null)return A.fU(r)
s=r.f
if(a instanceof A.A)return!!a[s]
return!!J.eO(a)[s]},
GK(a){var s,r=this
if(a==null)return A.fU(r)
if(typeof a!="object")return!1
if(Array.isArray(a))return!0
s=r.f
if(a instanceof A.A)return!!a[s]
return!!J.eO(a)[s]},
GJ(a){var s=this
if(a==null)return!1
if(typeof a=="object"){if(a instanceof A.A)return!!a[s.f]
return!0}if(typeof a=="function")return!0
return!1},
AN(a){if(typeof a=="object"){if(a instanceof A.A)return t.q.b(a)
return!0}if(typeof a=="function")return!0
return!1},
Gs(a){var s=this
if(a==null){if(A.fU(s))return a}else if(s.b(a))return a
throw A.aW(A.AJ(a,s),new Error())},
Gu(a){var s=this
if(a==null||s.b(a))return a
throw A.aW(A.AJ(a,s),new Error())},
AJ(a,b){return new A.fL("TypeError: "+A.Ac(a,A.bK(b,null)))},
Ic(a,b,c,d){if(A.BA(v.typeUniverse,a,b))return a
throw A.aW(A.Fp("The type argument '"+A.bK(a,null)+"' is not a subtype of the type variable bound '"+A.bK(b,null)+"' of type variable '"+c+"' in '"+d+"'."),new Error())},
Ac(a,b){return A.jE(a)+": type '"+A.bK(A.yh(a),null)+"' is not a subtype of type '"+b+"'"},
Fp(a){return new A.fL("TypeError: "+a)},
ck(a,b){return new A.fL("TypeError: "+A.Ac(a,b))},
GH(a){var s=this
return s.x.b(a)||A.xF(v.typeUniverse,s).b(a)},
GM(a){return a!=null},
bJ(a){if(a!=null)return a
throw A.aW(A.ck(a,"Object"),new Error())},
GQ(a){return!0},
FX(a){return a},
AO(a){return!1},
uB(a){return!0===a||!1===a},
y6(a){if(!0===a)return!0
if(!1===a)return!1
throw A.aW(A.ck(a,"bool"),new Error())},
FV(a){if(!0===a)return!0
if(!1===a)return!1
if(a==null)return a
throw A.aW(A.ck(a,"bool?"),new Error())},
bm(a){if(typeof a=="number")return a
throw A.aW(A.ck(a,"double"),new Error())},
FW(a){if(typeof a=="number")return a
if(a==null)return a
throw A.aW(A.ck(a,"double?"),new Error())},
dZ(a){return typeof a=="number"&&Math.floor(a)===a},
q(a){if(typeof a=="number"&&Math.floor(a)===a)return a
throw A.aW(A.ck(a,"int"),new Error())},
dY(a){if(typeof a=="number"&&Math.floor(a)===a)return a
if(a==null)return a
throw A.aW(A.ck(a,"int?"),new Error())},
GL(a){return typeof a=="number"},
eL(a){if(typeof a=="number")return a
throw A.aW(A.ck(a,"num"),new Error())},
y7(a){if(typeof a=="number")return a
if(a==null)return a
throw A.aW(A.ck(a,"num?"),new Error())},
GO(a){return typeof a=="string"},
n(a){if(typeof a=="string")return a
throw A.aW(A.ck(a,"String"),new Error())},
b6(a){if(typeof a=="string")return a
if(a==null)return a
throw A.aW(A.ck(a,"String?"),new Error())},
aa(a){if(A.AN(a))return a
throw A.aW(A.ck(a,"JSObject"),new Error())},
u9(a){if(a==null)return a
if(A.AN(a))return a
throw A.aW(A.ck(a,"JSObject?"),new Error())},
B_(a,b){var s,r,q
for(s="",r="",q=0;q<a.length;++q,r=", ")s+=r+A.bK(a[q],b)
return s},
Hk(a,b){var s,r,q,p,o,n,m=a.x,l=a.y
if(""===m)return"("+A.B_(l,b)+")"
s=l.length
r=m.split(",")
q=r.length-s
for(p="(",o="",n=0;n<s;++n,o=", "){p+=o
if(q===0)p+="{"
p+=A.bK(l[n],b)
if(q>=0)p+=" "+r[q];++q}return p+"})"},
AK(a3,a4,a5){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1=", ",a2=null
if(a5!=null){s=a5.length
if(a4==null)a4=A.d([],t.s)
else a2=a4.length
r=a4.length
for(q=s;q>0;--q)B.a.j(a4,"T"+(r+q))
for(p=t.X,o="<",n="",q=0;q<s;++q,n=a1){m=a4.length
l=m-1-q
if(!(l>=0))return A.a(a4,l)
o=o+n+a4[l]
k=a5[q]
j=k.w
if(!(j===2||j===3||j===4||j===5||k===p))o+=" extends "+A.bK(k,a4)}o+=">"}else o=""
p=a3.x
i=a3.y
h=i.a
g=h.length
f=i.b
e=f.length
d=i.c
c=d.length
b=A.bK(p,a4)
for(a="",a0="",q=0;q<g;++q,a0=a1)a+=a0+A.bK(h[q],a4)
if(e>0){a+=a0+"["
for(a0="",q=0;q<e;++q,a0=a1)a+=a0+A.bK(f[q],a4)
a+="]"}if(c>0){a+=a0+"{"
for(a0="",q=0;q<c;q+=3,a0=a1){a+=a0
if(d[q+1])a+="required "
a+=A.bK(d[q+2],a4)+" "+d[q]}a+="}"}if(a2!=null){a4.toString
a4.length=a2}return o+"("+a+") => "+b},
bK(a,b){var s,r,q,p,o,n,m,l=a.w
if(l===5)return"erased"
if(l===2)return"dynamic"
if(l===3)return"void"
if(l===1)return"Never"
if(l===4)return"any"
if(l===6){s=a.x
r=A.bK(s,b)
q=s.w
return(q===11||q===12?"("+r+")":r)+"?"}if(l===7)return"FutureOr<"+A.bK(a.x,b)+">"
if(l===8){p=A.HT(a.x)
o=a.y
return o.length>0?p+("<"+A.B_(o,b)+">"):p}if(l===10)return A.Hk(a,b)
if(l===11)return A.AK(a,b,null)
if(l===12)return A.AK(a.x,b,a.y)
if(l===13){n=a.x
m=b.length
n=m-1-n
if(!(n>=0&&n<m))return A.a(b,n)
return b[n]}return"?"},
HT(a){var s=A.BQ(a)
if(s!=null)return s
return"minified:"+a},
Fy(a,b){var s=a.tR[b]
while(typeof s=="string")s=a.tR[s]
return s},
Fx(a,b){var s,r,q,p,o,n=a.eT,m=n[b]
if(m==null)return A.tS(a,b,!1)
else if(typeof m=="number"){s=m
r=A.iX(a,5,"#")
q=A.tY(s)
for(p=0;p<s;++p)q[p]=r
o=A.iW(a,b,q)
n[b]=o
return o}else return m},
Fw(a,b){return A.Ax(a.tR,b)},
Fv(a,b){return A.Ax(a.eT,b)},
tS(a,b,c){var s,r=a.eC,q=r.get(b)
if(q!=null)return q
s=A.An(a,null,b,!1)
r.set(b,s)
return s},
iY(a,b,c){var s,r,q=b.z
if(q==null)q=b.z=new Map()
s=q.get(c)
if(s!=null)return s
r=A.An(a,b,c,!0)
q.set(c,r)
return r},
Ao(a,b,c){var s,r,q,p=b.Q
if(p==null)p=b.Q=new Map()
s=c.as
r=p.get(s)
if(r!=null)return r
q=A.xZ(a,b,c.w===9?c.y:[c])
p.set(s,q)
return q},
An(a,b,c,d){return A.Fj(A.Fd(a,b,c,d))},
dW(a,b){b.a=A.GB
b.b=A.GC
return b},
iX(a,b,c){var s,r,q=a.eC.get(c)
if(q!=null)return q
s=new A.cx(null,null)
s.w=b
s.as=c
r=A.dW(a,s)
a.eC.set(c,r)
return r},
Al(a,b,c){var s,r=b.as+"?",q=a.eC.get(r)
if(q!=null)return q
s=A.Ft(a,b,r,c)
a.eC.set(r,s)
return s},
Ft(a,b,c,d){var s,r,q
if(d){s=b.w
r=!0
if(!A.eQ(b))if(!(b===t.P||b===t.Be))if(s!==6)r=s===7&&A.fU(b.x)
if(r)return b
else if(s===1)return t.P}q=new A.cx(null,null)
q.w=6
q.x=b
q.as=c
return A.dW(a,q)},
Ak(a,b,c){var s,r=b.as+"/",q=a.eC.get(r)
if(q!=null)return q
s=A.Fr(a,b,r,c)
a.eC.set(r,s)
return s},
Fr(a,b,c,d){var s,r
if(d){s=b.w
if(A.eQ(b)||b===t.K)return b
else if(s===1)return A.iW(a,"aw",[b])
else if(b===t.P||b===t.Be)return t.eZ}r=new A.cx(null,null)
r.w=7
r.x=b
r.as=c
return A.dW(a,r)},
Fu(a,b){var s,r,q=""+b+"^",p=a.eC.get(q)
if(p!=null)return p
s=new A.cx(null,null)
s.w=13
s.x=b
s.as=q
r=A.dW(a,s)
a.eC.set(q,r)
return r},
iV(a){var s,r,q,p=a.length
for(s="",r="",q=0;q<p;++q,r=",")s+=r+a[q].as
return s},
Fq(a){var s,r,q,p,o,n=a.length
for(s="",r="",q=0;q<n;q+=3,r=","){p=a[q]
o=a[q+1]?"!":":"
s+=r+p+o+a[q+2].as}return s},
iW(a,b,c){var s,r,q,p=b
if(c.length>0)p+="<"+A.iV(c)+">"
s=a.eC.get(p)
if(s!=null)return s
r=new A.cx(null,null)
r.w=8
r.x=b
r.y=c
if(c.length>0)r.c=c[0]
r.as=p
q=A.dW(a,r)
a.eC.set(p,q)
return q},
xZ(a,b,c){var s,r,q,p,o,n
if(b.w===9){s=b.x
r=b.y.concat(c)}else{r=c
s=b}q=s.as+(";<"+A.iV(r)+">")
p=a.eC.get(q)
if(p!=null)return p
o=new A.cx(null,null)
o.w=9
o.x=s
o.y=r
o.as=q
n=A.dW(a,o)
a.eC.set(q,n)
return n},
Am(a,b,c){var s,r,q="+"+(b+"("+A.iV(c)+")"),p=a.eC.get(q)
if(p!=null)return p
s=new A.cx(null,null)
s.w=10
s.x=b
s.y=c
s.as=q
r=A.dW(a,s)
a.eC.set(q,r)
return r},
Aj(a,b,c){var s,r,q,p,o,n=b.as,m=c.a,l=m.length,k=c.b,j=k.length,i=c.c,h=i.length,g="("+A.iV(m)
if(j>0){s=l>0?",":""
g+=s+"["+A.iV(k)+"]"}if(h>0){s=l>0?",":""
g+=s+"{"+A.Fq(i)+"}"}r=n+(g+")")
q=a.eC.get(r)
if(q!=null)return q
p=new A.cx(null,null)
p.w=11
p.x=b
p.y=c
p.as=r
o=A.dW(a,p)
a.eC.set(r,o)
return o},
y_(a,b,c,d){var s,r=b.as+("<"+A.iV(c)+">"),q=a.eC.get(r)
if(q!=null)return q
s=A.Fs(a,b,c,r,d)
a.eC.set(r,s)
return s},
Fs(a,b,c,d,e){var s,r,q,p,o,n,m,l
if(e){s=c.length
r=A.tY(s)
for(q=0,p=0;p<s;++p){o=c[p]
if(o.w===1){r[p]=o;++q}}if(q>0){n=A.e_(a,b,r,0)
m=A.fQ(a,c,r,0)
return A.y_(a,n,m,c!==m)}}l=new A.cx(null,null)
l.w=12
l.x=b
l.y=c
l.as=d
return A.dW(a,l)},
Fd(a,b,c,d){return{u:a,e:b,r:c,s:[],p:0,n:d}},
Fj(a){var s,r,q,p,o,n,m,l=a.r,k=a.s
for(s=l.length,r=0;r<s;){q=l.charCodeAt(r)
if(q>=48&&q<=57)r=A.Ff(r+1,q,l,k)
else if((((q|32)>>>0)-97&65535)<26||q===95||q===36||q===124)r=A.Af(a,r,l,k,!1)
else if(q===46)r=A.Af(a,r,l,k,!0)
else{++r
switch(q){case 44:break
case 58:k.push(!1)
break
case 33:k.push(!0)
break
case 59:k.push(A.eD(a.u,a.e,k.pop()))
break
case 94:k.push(A.Fu(a.u,k.pop()))
break
case 35:k.push(A.iX(a.u,5,"#"))
break
case 64:k.push(A.iX(a.u,2,"@"))
break
case 126:k.push(A.iX(a.u,3,"~"))
break
case 60:k.push(a.p)
a.p=k.length
break
case 62:A.Fh(a,k)
break
case 38:A.Fg(a,k)
break
case 63:p=a.u
k.push(A.Al(p,A.eD(p,a.e,k.pop()),a.n))
break
case 47:p=a.u
k.push(A.Ak(p,A.eD(p,a.e,k.pop()),a.n))
break
case 40:k.push(-3)
k.push(a.p)
a.p=k.length
break
case 41:A.Fe(a,k)
break
case 91:k.push(a.p)
a.p=k.length
break
case 93:o=k.splice(a.p)
A.Ag(a.u,a.e,o)
a.p=k.pop()
k.push(o)
k.push(-1)
break
case 123:k.push(a.p)
a.p=k.length
break
case 125:o=k.splice(a.p)
A.Fk(a.u,a.e,o)
a.p=k.pop()
k.push(o)
k.push(-2)
break
case 43:n=l.indexOf("(",r)
k.push(l.substring(r,n))
k.push(-4)
k.push(a.p)
a.p=k.length
r=n+1
break
default:throw"Bad character "+q}}}m=k.pop()
return A.eD(a.u,a.e,m)},
Ff(a,b,c,d){var s,r,q=b-48
for(s=c.length;a<s;++a){r=c.charCodeAt(a)
if(!(r>=48&&r<=57))break
q=q*10+(r-48)}d.push(q)
return a},
Af(a,b,c,d,e){var s,r,q,p,o,n,m=b+1
for(s=c.length;m<s;++m){r=c.charCodeAt(m)
if(r===46){if(e)break
e=!0}else{if(!((((r|32)>>>0)-97&65535)<26||r===95||r===36||r===124))q=r>=48&&r<=57
else q=!0
if(!q)break}}p=c.substring(b,m)
if(e){s=a.u
o=a.e
if(o.w===9)o=o.x
n=A.Fy(s,o.x)[p]
if(n==null)A.l('No "'+p+'" in "'+A.Et(o)+'"')
d.push(A.iY(s,o,n))}else d.push(p)
return m},
Fh(a,b){var s,r=a.u,q=A.Ae(a,b),p=b.pop()
if(typeof p=="string")b.push(A.iW(r,p,q))
else{s=A.eD(r,a.e,p)
switch(s.w){case 11:b.push(A.y_(r,s,q,a.n))
break
default:b.push(A.xZ(r,s,q))
break}}},
Fe(a,b){var s,r,q,p=a.u,o=b.pop(),n=null,m=null
if(typeof o=="number")switch(o){case-1:n=b.pop()
break
case-2:m=b.pop()
break
default:b.push(o)
break}else b.push(o)
s=A.Ae(a,b)
o=b.pop()
switch(o){case-3:o=b.pop()
if(n==null)n=p.sEA
if(m==null)m=p.sEA
r=A.eD(p,a.e,o)
q=new A.lw()
q.a=s
q.b=n
q.c=m
b.push(A.Aj(p,r,q))
return
case-4:b.push(A.Am(p,b.pop(),s))
return
default:throw A.e(A.jj("Unexpected state under `()`: "+A.B(o)))}},
Fg(a,b){var s=b.pop()
if(0===s){b.push(A.iX(a.u,1,"0&"))
return}if(1===s){b.push(A.iX(a.u,4,"1&"))
return}throw A.e(A.jj("Unexpected extended operation "+A.B(s)))},
Ae(a,b){var s=b.splice(a.p)
A.Ag(a.u,a.e,s)
a.p=b.pop()
return s},
eD(a,b,c){if(typeof c=="string")return A.iW(a,c,a.sEA)
else if(typeof c=="number"){b.toString
return A.Fi(a,b,c)}else return c},
Ag(a,b,c){var s,r=c.length
for(s=0;s<r;++s)c[s]=A.eD(a,b,c[s])},
Fk(a,b,c){var s,r=c.length
for(s=2;s<r;s+=3)c[s]=A.eD(a,b,c[s])},
Fi(a,b,c){var s,r,q=b.w
if(q===9){if(c===0)return b.x
s=b.y
r=s.length
if(c<=r)return s[c-1]
c-=r
b=b.x
q=b.w}else if(c===0)return b
if(q!==8)throw A.e(A.jj("Indexed base must be an interface type"))
s=b.y
if(c<=s.length)return s[c-1]
throw A.e(A.jj("Bad index "+c+" for "+b.p(0)))},
BA(a,b,c){var s,r=b.d
if(r==null)r=b.d=new Map()
s=r.get(c)
if(s==null){s=A.b7(a,b,null,c,null)
r.set(c,s)}return s},
b7(a,b,c,d,e){var s,r,q,p,o,n,m,l,k,j,i
if(b===d)return!0
if(A.eQ(d))return!0
s=b.w
if(s===4)return!0
if(A.eQ(b))return!1
if(b.w===1)return!0
r=s===13
if(r)if(A.b7(a,c[b.x],c,d,e))return!0
q=d.w
p=t.P
if(b===p||b===t.Be){if(q===7)return A.b7(a,b,c,d.x,e)
return d===p||d===t.Be||q===6}if(d===t.K){if(s===7)return A.b7(a,b.x,c,d,e)
return s!==6}if(s===7){if(!A.b7(a,b.x,c,d,e))return!1
return A.b7(a,A.xF(a,b),c,d,e)}if(s===6)return A.b7(a,p,c,d,e)&&A.b7(a,b.x,c,d,e)
if(q===7){if(A.b7(a,b,c,d.x,e))return!0
return A.b7(a,b,c,A.xF(a,d),e)}if(q===6)return A.b7(a,b,c,p,e)||A.b7(a,b,c,d.x,e)
if(r)return!1
p=s!==11
if((!p||s===12)&&d===t.BO)return!0
o=s===10
if(o&&d===t.op)return!0
if(q===12){if(b===t.ud)return!0
if(s!==12)return!1
n=b.y
m=d.y
l=n.length
if(l!==m.length)return!1
c=c==null?n:n.concat(c)
e=e==null?m:m.concat(e)
for(k=0;k<l;++k){j=n[k]
i=m[k]
if(!A.b7(a,j,c,i,e)||!A.b7(a,i,e,j,c))return!1}return A.AM(a,b.x,c,d.x,e)}if(q===11){if(b===t.ud)return!0
if(p)return!1
return A.AM(a,b,c,d,e)}if(s===8){if(q!==8)return!1
return A.GI(a,b,c,d,e)}if(o&&q===10)return A.GN(a,b,c,d,e)
return!1},
AM(a3,a4,a5,a6,a7){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2
if(!A.b7(a3,a4.x,a5,a6.x,a7))return!1
s=a4.y
r=a6.y
q=s.a
p=r.a
o=q.length
n=p.length
if(o>n)return!1
m=n-o
l=s.b
k=r.b
j=l.length
i=k.length
if(o+j<n+i)return!1
for(h=0;h<o;++h){g=q[h]
if(!A.b7(a3,p[h],a7,g,a5))return!1}for(h=0;h<m;++h){g=l[h]
if(!A.b7(a3,p[o+h],a7,g,a5))return!1}for(h=0;h<i;++h){g=l[m+h]
if(!A.b7(a3,k[h],a7,g,a5))return!1}f=s.c
e=r.c
d=f.length
c=e.length
for(b=0,a=0;a<c;a+=3){a0=e[a]
for(;;){if(b>=d)return!1
a1=f[b]
b+=3
if(a0<a1)return!1
a2=f[b-2]
if(a1<a0){if(a2)return!1
continue}g=e[a+1]
if(a2&&!g)return!1
g=f[b-1]
if(!A.b7(a3,e[a+2],a7,g,a5))return!1
break}}while(b<d){if(f[b+1])return!1
b+=3}return!0},
GI(a,b,c,d,e){var s,r,q,p,o,n=b.x,m=d.x
while(n!==m){s=a.tR[n]
if(s==null)return!1
if(typeof s=="string"){n=s
continue}r=s[m]
if(r==null)return!1
q=r.length
p=q>0?new Array(q):v.typeUniverse.sEA
for(o=0;o<q;++o)p[o]=A.iY(a,b,r[o])
return A.AA(a,p,null,c,d.y,e)}return A.AA(a,b.y,null,c,d.y,e)},
AA(a,b,c,d,e,f){var s,r=b.length
for(s=0;s<r;++s)if(!A.b7(a,b[s],d,e[s],f))return!1
return!0},
GN(a,b,c,d,e){var s,r=b.y,q=d.y,p=r.length
if(p!==q.length)return!1
if(b.x!==d.x)return!1
for(s=0;s<p;++s)if(!A.b7(a,r[s],c,q[s],e))return!1
return!0},
fU(a){var s=a.w,r=!0
if(!(a===t.P||a===t.Be))if(!A.eQ(a))if(s!==6)r=s===7&&A.fU(a.x)
return r},
eQ(a){var s=a.w
return s===2||s===3||s===4||s===5||a===t.X},
Ax(a,b){var s,r,q=Object.keys(b),p=q.length
for(s=0;s<p;++s){r=q[s]
a[r]=b[r]}},
tY(a){return a>0?new Array(a):v.typeUniverse.sEA},
cx:function cx(a,b){var _=this
_.a=a
_.b=b
_.r=_.f=_.d=_.c=null
_.w=0
_.as=_.Q=_.z=_.y=_.x=null},
lw:function lw(){this.c=this.b=this.a=null},
lN:function lN(a){this.a=a},
lv:function lv(){},
fL:function fL(a){this.a=a},
F_(){var s,r,q
if(self.scheduleImmediate!=null)return A.I3()
if(self.MutationObserver!=null&&self.document!=null){s={}
r=self.document.createElement("div")
q=self.document.createElement("span")
s.a=null
new self.MutationObserver(A.fS(new A.rI(s),1)).observe(r,{childList:true})
return new A.rH(s,r,q)}else if(self.setImmediate!=null)return A.I4()
return A.I5()},
F0(a){self.scheduleImmediate(A.fS(new A.rJ(t.O.a(a)),0))},
F1(a){self.setImmediate(A.fS(new A.rK(t.O.a(a)),0))},
F2(a){A.zS(B.a4,t.O.a(a))},
zS(a,b){return A.Fo(0,b)},
Fo(a,b){var s=new A.tQ()
s.kZ(a,b)
return s},
a5(a){return new A.lo(new A.U($.V,a.h("U<0>")),a.h("lo<0>"))},
a4(a,b){a.$2(0,null)
b.b=!0
return b.a},
C(a,b){A.AB(a,b)},
a3(a,b){b.cz(a)},
a2(a,b){b.e0(A.au(a),A.bi(a))},
AB(a,b){var s,r,q=new A.ue(b),p=new A.uf(b)
if(a instanceof A.U)a.ip(q,p,t.z)
else{s=t.z
if(a instanceof A.U)a.df(q,p,s)
else{r=new A.U($.V,t._)
r.a=8
r.c=a
r.ip(q,p,s)}}},
a0(a){var s=function(b,c){return function(d,e){while(true){try{b(d,e)
break}catch(q){e=q
d=c}}}}(a,1),r=$.V
return r.f_(r,t.xZ.a(new A.v1(s)),t.H,t.S,t.z)},
eM(a,b,c){var s,r,q,p
if(b===0){s=c.c
if(s!=null)s.cm(null)
else c.a.aO()
return}else if(b===1){s=c.c
if(s!=null){r=A.au(a)
q=A.bi(a)
s.bf(new A.aZ(r,q))}else{s=A.au(a)
r=A.bi(a)
q=c.a
if(q.b>=4)A.l(q.bZ())
p=A.AL(s,r)
q.bv(p.a,p.b)
q.aO()}return}t.xZ.a(b)
if(a instanceof A.iq){if(c.c!=null){b.$2(2,null)
return}s=a.b
if(s===0){s=a.a
r=c.a
s=A.j(r).c.a(c.$ti.c.a(s))
if(r.b>=4)A.l(r.bZ())
r.bL(s)
A.wT(new A.uc(c,b))
return}else if(s===1){s=c.$ti.h("an<1>").a(t.c1.a(a.a))
c.a.nI(s,!1).fF(new A.ud(c,b),t.P)
return}}A.AB(a,b)},
B6(a){var s=a.a
return new A.dU(s,A.j(s).h("dU<1>"))},
F3(a,b){var s=null,r=new A.lq(new A.cO(s,s,s,s,b.h("cO<0>")),b.h("lq<0>"))
r.kV(a,b)
return r},
AT(a,b){return A.F3(a,b)},
Kw(a){return new A.iq(a,1)},
Ad(a){return new A.iq(a,0)},
Ai(a,b,c){return 0},
jk(a){var s
if(t.yt.b(a)){s=a.gcL()
if(s!=null)return s}return B.N},
zc(a,b){var s
b.a(a)
s=new A.U($.V,b.h("U<0>"))
s.bM(a)
return s},
zb(a,b){var s
if(!b.b(null))throw A.e(A.dz(null,"computation","The type parameter is not nullable"))
s=new A.U($.V,b.h("U<0>"))
A.EH(a,new A.nd(null,s,b))
return s},
zd(a,b){var s,r,q,p,o,n,m,l,k,j,i,h={},g=null,f=!1,e=new A.U($.V,b.h("U<h<0>>"))
h.a=null
h.b=0
h.c=h.d=null
s=new A.nf(h,g,f,e)
try{for(n=a.length,m=t.P,l=0,k=0;l<a.length;a.length===n||(0,A.o)(a),++l){r=a[l]
q=k
r.df(new A.ne(h,q,e,b,g,f),s,m)
k=++h.b}if(k===0){n=e
n.cm(A.d([],b.h("p<0>")))
return n}h.a=A.af(k,null,!1,b.h("0?"))}catch(j){p=A.au(j)
o=A.bi(j)
if(h.b===0||f){n=e
m=p
k=o
i=A.uA(m,k)
m=new A.aZ(m,k==null?A.jk(m):k)
n.cl(m)
return n}else{h.d=p
h.c=o}}return e},
uA(a,b){var s=$.V
if(s===B.v)return null
s.lJ(s,a,b)
return null},
AL(a,b){if($.V!==B.v)A.uA(a,b)
if(b==null)if(t.yt.b(a)){b=a.gcL()
if(b==null){A.xC(a,B.N)
b=B.N}}else b=B.N
else if(t.yt.b(a))A.xC(a,b)
return new A.aZ(a,b)},
F7(a,b,c){var s=new A.U(b,c.h("U<0>"))
c.a(a)
s.a=8
s.c=a
return s},
xT(a,b,c){var s,r,q,p,o,n={},m=n.a=a
for(s=t._;r=m.a,(r&4)!==0;m=a){a=s.a(m.c)
n.a=a}if(m===b){s=A.EA()
b.cl(new A.aZ(new A.co(!0,m,null,"Cannot complete a future with itself"),s))
return}q=b.a&1
s=m.a=r|q
if((s&24)===0){p=t.f7.a(b.c)
b.a=b.a&1|4
b.c=m
m.i9(p)
return}if(!c)if(b.c==null)m=(s&16)===0||q!==0
else m=!1
else m=!0
if(m){p=b.cS()
b.dB(n.a)
A.eA(b,p)
return}b.a^=2
o=b.b
o.c3(o,new A.ta(n,b))},
eA(a,b){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e={},d=e.a=a
for(s=t.n,r=t.f7;;){q={}
p=d.a
o=(p&16)===0
n=!o
if(b==null){if(n&&(p&1)===0){m=s.a(d.c)
d=d.b
d.c0(d,m.a,m.b)}return}q.a=b
l=b.a
for(d=b;l!=null;d=l,l=k){d.a=null
A.eA(e.a,d)
q.a=l
k=l.a}j=e.a.c
q.b=n
q.c=j
if(o){p=d.c
p=(p&1)!==0||(p&15)===8}else p=!0
if(p){i=d.b.b
h=$.V
if(h!==i)$.V=i
else h=null
d=d.c
if((d&15)===8)new A.te(q,e,n).$0()
else if(o){if((d&1)!==0)new A.td(q,j).$0()}else if((d&2)!==0)new A.tc(e,q).$0()
if(h!=null)$.V=h
d=q.c
if(d instanceof A.U){p=q.a.$ti
p=p.h("aw<2>").b(d)||!p.y[1].b(d)}else p=!1
if(p){g=q.a.b
if((d.a&24)!==0){f=r.a(g.c)
g.c=null
b=g.dJ(f)
g.a=d.a&30|g.a&1
g.c=d.c
e.a=d
continue}else A.xT(d,g,!0)
return}}g=q.a.b
f=r.a(g.c)
g.c=null
b=g.dJ(f)
d=q.b
p=q.c
if(!d){g.$ti.c.a(p)
g.a=8
g.c=p}else{s.a(p)
g.a=g.a&1|16
g.c=p}e.a=g
d=g}},
Hl(a,b){var s=t.nW
if(s.b(a))return b.f_(b,s.a(a),t.z,t.K,t.l)
s=t.h_
if(s.b(a))return b.dH(b,s.a(a),t.z,t.K)
throw A.e(A.dz(a,"onError",u.c))},
H_(){var s,r
for(s=$.fO;s!=null;s=$.fO){$.j6=null
r=s.b
$.fO=r
if(r==null)$.j5=null
s.a.$0()}},
HB(){$.ya=!0
try{A.H_()}finally{$.j6=null
$.ya=!1
if($.fO!=null)$.yC().$1(A.Bh())}},
B1(a){var s=new A.lp(a),r=$.j5
if(r==null){$.fO=$.j5=s
if(!$.ya)$.yC().$1(A.Bh())}else $.j5=r.b=s},
Hv(a){var s,r,q,p=$.fO
if(p==null){A.B1(a)
$.j6=$.j5
return}s=new A.lp(a)
r=$.j6
if(r==null){s.b=p
$.fO=$.j6=s}else{q=r.b
s.b=q
$.j6=r.b=s
if(q==null)$.j5=s}},
wT(a){var s=$.V
if(B.v===s){A.ye(B.v,a)
return}A.ye(s,s.c2(s,a,t.H))
return},
zQ(a,b){var s=null,r=b.h("cO<0>"),q=new A.cO(s,s,s,s,r)
q.bL(a)
q.hg()
return new A.dU(q,r.h("dU<1>"))},
Ka(a,b){return new A.cj(A.bQ(a,"stream",t.K),b.h("cj<0>"))},
yf(a){var s,r,q,p
if(a==null)return
try{a.$0()}catch(q){s=A.au(q)
r=A.bi(q)
p=$.V
p.c0(p,A.bJ(s),t.l.a(r))}},
EZ(a){return new A.rG(a)},
xS(a,b,c){var s=b==null?A.I6():b
return a.dH(a,t.j4.t(c).h("1(2)").a(s),t.H,c)},
Aa(a,b){if(b==null)b=A.I7()
if(t.sp.b(b))return a.f_(a,t.nW.a(b),t.z,t.K,t.l)
if(t.eC.b(b))return a.dH(a,t.h_.a(b),t.z,t.K)
throw A.e(A.aY("handleError callback must take either an Object (the error), or both an Object (the error) and a StackTrace.",null))},
H2(a){},
H4(a,b){var s=$.V
s.c0(s,a,b)},
H3(){},
Hu(a,b,c,d){var s,r,q,p
try{b.$1(a.$0())}catch(p){s=A.au(p)
r=A.bi(p)
q=A.uA(s,r)
if(q!=null)c.$2(q.a,q.b)
else c.$2(s,r)}},
G7(a,b,c){var s=a.b8()
if(s!==$.eR())s.cF(new A.uk(b,c))
else b.bf(c)},
G8(a,b){return new A.uj(a,b)},
EH(a,b){var s=$.V
if(s===B.v)return s.hr(s,a,t.O.a(b))
return s.hr(s,a,t.O.a(s.o0(b)))},
Ht(a,b){A.Hv(new A.uR(a,b))},
ye(a,b){if(B.v!==a)b=a.iK(b,t.H)
A.B1(b)},
rI:function rI(a){this.a=a},
rH:function rH(a,b,c){this.a=a
this.b=b
this.c=c},
rJ:function rJ(a){this.a=a},
rK:function rK(a){this.a=a},
tQ:function tQ(){},
tR:function tR(a,b){this.a=a
this.b=b},
lo:function lo(a,b){this.a=a
this.b=!1
this.$ti=b},
ue:function ue(a){this.a=a},
uf:function uf(a){this.a=a},
v1:function v1(a){this.a=a},
uc:function uc(a,b){this.a=a
this.b=b},
ud:function ud(a,b){this.a=a
this.b=b},
lq:function lq(a,b){var _=this
_.a=a
_.b=!1
_.c=null
_.$ti=b},
rP:function rP(a,b){this.a=a
this.b=b},
rQ:function rQ(a,b){this.a=a
this.b=b},
rM:function rM(a){this.a=a},
rN:function rN(a,b){this.a=a
this.b=b},
rO:function rO(a,b,c){this.a=a
this.b=b
this.c=c},
rL:function rL(a){this.a=a},
iq:function iq(a,b){this.a=a
this.b=b},
W:function W(a,b){var _=this
_.a=a
_.e=_.d=_.c=_.b=null
_.$ti=b},
M:function M(a,b){this.a=a
this.$ti=b},
aZ:function aZ(a,b){this.a=a
this.b=b},
nd:function nd(a,b,c){this.a=a
this.b=b
this.c=c},
nf:function nf(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
ne:function ne(a,b,c,d,e,f){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f},
ie:function ie(){},
cd:function cd(a,b){this.a=a
this.$ti=b},
dp:function dp(a,b,c,d,e){var _=this
_.a=null
_.b=a
_.c=b
_.d=c
_.e=d
_.$ti=e},
U:function U(a,b){var _=this
_.a=0
_.b=a
_.c=null
_.$ti=b},
t7:function t7(a,b){this.a=a
this.b=b},
tb:function tb(a,b){this.a=a
this.b=b},
ta:function ta(a,b){this.a=a
this.b=b},
t9:function t9(a,b){this.a=a
this.b=b},
t8:function t8(a,b){this.a=a
this.b=b},
te:function te(a,b,c){this.a=a
this.b=b
this.c=c},
tf:function tf(a,b){this.a=a
this.b=b},
tg:function tg(a){this.a=a},
td:function td(a,b){this.a=a
this.b=b},
tc:function tc(a,b){this.a=a
this.b=b},
lp:function lp(a){this.a=a
this.b=null},
an:function an(){},
pF:function pF(a){this.a=a},
pG:function pG(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
pD:function pD(a,b){this.a=a
this.b=b},
pE:function pE(){},
pH:function pH(a,b){this.a=a
this.b=b},
pI:function pI(a,b){this.a=a
this.b=b},
et:function et(){},
kA:function kA(){},
eI:function eI(){},
tP:function tP(a){this.a=a},
tO:function tO(a){this.a=a},
ia:function ia(){},
cO:function cO(a,b,c,d,e){var _=this
_.a=null
_.b=0
_.c=null
_.d=a
_.e=b
_.f=c
_.r=d
_.$ti=e},
dU:function dU(a,b){this.a=a
this.$ti=b},
ez:function ez(a,b,c,d,e,f,g){var _=this
_.w=a
_.a=b
_.b=c
_.c=d
_.d=e
_.e=f
_.r=_.f=null
_.$ti=g},
lm:function lm(){},
rG:function rG(a){this.a=a},
rF:function rF(a){this.a=a},
c3:function c3(a,b,c,d){var _=this
_.c=a
_.a=b
_.b=c
_.$ti=d},
bl:function bl(){},
rU:function rU(a,b,c){this.a=a
this.b=b
this.c=c},
rT:function rT(a){this.a=a},
iU:function iU(){},
dl:function dl(){},
dk:function dk(a,b){this.b=a
this.a=null
this.$ti=b},
fw:function fw(a,b){this.b=a
this.c=b
this.a=null},
lt:function lt(){},
c2:function c2(a){var _=this
_.a=0
_.c=_.b=null
_.$ti=a},
tM:function tM(a,b){this.a=a
this.b=b},
fy:function fy(a,b){var _=this
_.a=1
_.b=a
_.c=null
_.$ti=b},
cj:function cj(a,b){var _=this
_.a=null
_.b=a
_.c=!1
_.$ti=b},
ij:function ij(a){this.$ti=a},
ix:function ix(a,b){this.b=a
this.$ti=b},
tt:function tt(a,b){this.a=a
this.b=b},
iy:function iy(a,b,c,d,e){var _=this
_.a=null
_.b=0
_.c=null
_.d=a
_.e=b
_.f=c
_.r=d
_.$ti=e},
uk:function uk(a,b){this.a=a
this.b=b},
uj:function uj(a,b){this.a=a
this.b=b},
ik:function ik(){},
fz:function fz(a,b,c,d,e,f,g){var _=this
_.w=a
_.x=null
_.a=b
_.b=c
_.c=d
_.d=e
_.e=f
_.r=_.f=null
_.$ti=g},
iw:function iw(a,b,c){this.b=a
this.a=b
this.$ti=c},
rp:function rp(){},
rr:function rr(a,b,c){this.a=a
this.b=b
this.c=c},
rq:function rq(a,b){this.a=a
this.b=b},
uR:function uR(a,b){this.a=a
this.b=b},
xU(a,b){var s=a[b]
return s===a?null:s},
xW(a,b,c){if(c==null)a[b]=a
else a[b]=c},
xV(){var s=Object.create(null)
A.xW(s,"<non-identifier-key>",s)
delete s["<non-identifier-key>"]
return s},
k4(a,b,c,d){if(b==null){if(a==null)return new A.bN(c.h("@<0>").t(d).h("bN<1,2>"))
b=A.If()}else{if(A.Io()===b&&A.In()===a)return new A.hn(c.h("@<0>").t(d).h("hn<1,2>"))
if(a==null)a=A.Ie()}return A.Fb(a,b,null,c,d)},
ay(a,b,c){return b.h("@<0>").t(c).h("k3<1,2>").a(A.Br(a,new A.bN(b.h("@<0>").t(c).h("bN<1,2>"))))},
w(a,b){return new A.bN(a.h("@<0>").t(b).h("bN<1,2>"))},
Fb(a,b,c,d,e){return new A.ir(a,b,new A.tq(d),d.h("@<0>").t(e).h("ir<1,2>"))},
k5(a){return new A.cf(a.h("cf<0>"))},
aR(a){return new A.cf(a.h("cf<0>"))},
DU(a,b){return b.h("xw<0>").a(A.II(a,new A.cf(b.h("cf<0>"))))},
xX(){var s=Object.create(null)
s["<non-identifier-key>"]=s
delete s["<non-identifier-key>"]
return s},
Fc(a,b,c){var s=new A.c1(a,b,c.h("c1<0>"))
s.c=a.e
return s},
Gf(a,b){return J.H(a,b)},
Gg(a){return J.bB(a)},
DM(a,b){return A.Z(a,0,b)},
eg(a,b){var s=J.x(a)
if(s.k())return s.gn()
return null},
ht(a,b,c){var s=A.k4(null,null,b,c)
s.F(0,a)
return s},
zq(a,b){var s,r,q=A.k5(b)
for(s=a.length,r=0;r<a.length;a.length===s||(0,A.o)(a),++r)q.j(0,b.a(a[r]))
return q},
hu(a,b){var s=A.k5(b)
s.F(0,a)
return s},
DV(a,b){var s=t.hO
return J.yT(s.a(a),s.a(b))},
xy(a){var s,r
if(A.yt(a))return"{...}"
s=new A.as("")
try{r={}
B.a.j($.c5,a)
s.a+="{"
r.a=!0
a.a_(0,new A.of(r,s))
s.a+="}"}finally{if(0>=$.c5.length)return A.a($.c5,-1)
$.c5.pop()}r=s.a
return r.charCodeAt(0)==0?r:r},
DY(a,b,c){var s,r=A.J(b),q=new J.b0(b,b.length,r.h("b0<1>")),p=J.x(c),o=q.k(),n=p.k()
r=r.c
for(;;){if(!(o&&n))break
s=q.d
if(s==null)s=r.a(s)
a.m(0,s,p.gn())
o=q.k()
n=p.k()}if(o||n)throw A.e(A.aY("Iterables do not have same length.",null))},
im:function im(){},
tj:function tj(a){this.a=a},
ip:function ip(a){var _=this
_.a=0
_.e=_.d=_.c=_.b=null
_.$ti=a},
eB:function eB(a,b){this.a=a
this.$ti=b},
io:function io(a,b,c){var _=this
_.a=a
_.b=b
_.c=0
_.d=null
_.$ti=c},
ir:function ir(a,b,c,d){var _=this
_.w=a
_.x=b
_.y=c
_.a=0
_.f=_.e=_.d=_.c=_.b=null
_.r=0
_.$ti=d},
tq:function tq(a){this.a=a},
cf:function cf(a){var _=this
_.a=0
_.f=_.e=_.d=_.c=_.b=null
_.r=0
_.$ti=a},
is:function is(a){var _=this
_.a=0
_.f=_.e=_.d=_.c=_.b=null
_.r=0
_.$ti=a},
lA:function lA(a){this.a=a
this.c=this.b=null},
c1:function c1(a,b,c){var _=this
_.a=a
_.b=b
_.d=_.c=null
_.$ti=c},
dO:function dO(a,b){this.a=a
this.$ti=b},
z:function z(){},
R:function R(){},
oe:function oe(a){this.a=a},
of:function of(a,b){this.a=a
this.b=b},
iu:function iu(a,b){this.a=a
this.$ti=b},
iv:function iv(a,b,c){var _=this
_.a=a
_.b=b
_.c=null
_.$ti=c},
cN:function cN(){},
fJ:function fJ(){},
H7(a,b){var s,r,q,p=null
try{p=JSON.parse(a)}catch(r){s=A.au(r)
q=A.O(String(s),null,null)
throw A.e(q)}q=A.ul(p)
return q},
ul(a){var s
if(a==null)return null
if(typeof a!="object")return a
if(!Array.isArray(a))return new A.lx(a,Object.create(null))
for(s=0;s<a.length;++s)a[s]=A.ul(a[s])
return a},
FN(a,b,c){var s,r,q,p,o=c-b
if(o<=4096)s=$.Cu()
else s=new Uint8Array(o)
for(r=J.X(a),q=0;q<o;++q){p=r.i(a,b+q)
if((p&255)!==p)p=255
s[q]=p}return s},
FM(a,b,c,d){var s=a?$.Ct():$.Cs()
if(s==null)return null
if(0===c&&d===b.length)return A.Aw(s,b)
return A.Aw(s,b.subarray(c,d))},
Aw(a,b){var s,r
try{s=a.decode(b)
return s}catch(r){}return null},
z_(a,b,c,d,e,f){if(B.c.B(f,4)!==0)throw A.e(A.O("Invalid base64 padding, padded length must be multiple of four, is "+f,a,c))
if(d+e!==f)throw A.e(A.O("Invalid base64 padding, '=' not at the end",a,b))
if(e>2)throw A.e(A.O("Invalid base64 padding, more than two '=' characters",a,b))},
F6(a,b,c,d,a0,a1){var s,r,q,p,o,n,m,l,k,j,i="Invalid encoding before padding",h="Invalid character",g=B.c.K(a1,2),f=a1&3,e=$.yD()
for(s=a.length,r=e.length,q=d.$flags|0,p=b,o=0;p<c;++p){if(!(p<s))return A.a(a,p)
n=a.charCodeAt(p)
o|=n
m=n&127
if(!(m<r))return A.a(e,m)
l=e[m]
if(l>=0){g=(g<<6|l)&16777215
f=f+1&3
if(f===0){k=a0+1
q&2&&A.f(d)
m=d.length
if(!(a0<m))return A.a(d,a0)
d[a0]=g>>>16&255
a0=k+1
if(!(k<m))return A.a(d,k)
d[k]=g>>>8&255
k=a0+1
if(!(a0<m))return A.a(d,a0)
d[a0]=g&255
a0=k
g=0}continue}else if(l===-1&&f>1){if(o>127)break
if(f===3){if((g&3)!==0)throw A.e(A.O(i,a,p))
k=a0+1
q&2&&A.f(d)
s=d.length
if(!(a0<s))return A.a(d,a0)
d[a0]=g>>>10
if(!(k<s))return A.a(d,k)
d[k]=g>>>2}else{if((g&15)!==0)throw A.e(A.O(i,a,p))
q&2&&A.f(d)
if(!(a0<d.length))return A.a(d,a0)
d[a0]=g>>>4}j=(3-f)*3
if(n===37)j+=2
return A.A8(a,p+1,c,-j-1)}throw A.e(A.O(h,a,p))}if(o>=0&&o<=127)return(g<<2|f)>>>0
for(p=b;p<c;++p){if(!(p<s))return A.a(a,p)
if(a.charCodeAt(p)>127)break}throw A.e(A.O(h,a,p))},
F4(a,b,c,d){var s=A.F5(a,b,c),r=(d&3)+(s-b),q=B.c.K(r,2)*3,p=r&3
if(p!==0&&s<c)q+=p-1
if(q>0)return new Uint8Array(q)
return $.Cp()},
F5(a,b,c){var s,r=a.length,q=c,p=q,o=0
for(;;){if(!(p>b&&o<2))break
A:{--p
if(!(p>=0&&p<r))return A.a(a,p)
s=a.charCodeAt(p)
if(s===61){++o
q=p
break A}if((s|32)===100){if(p===b)break;--p
if(!(p>=0&&p<r))return A.a(a,p)
s=a.charCodeAt(p)}if(s===51){if(p===b)break;--p
if(!(p>=0&&p<r))return A.a(a,p)
s=a.charCodeAt(p)}if(s===37){++o
q=p
break A}break}}return q},
A8(a,b,c,d){var s,r,q
if(b===c)return d
s=-d-1
for(r=a.length;s>0;){if(!(b<r))return A.a(a,b)
q=a.charCodeAt(b)
if(s===3){if(q===61){s-=3;++b
break}if(q===37){--s;++b
if(b===c)break
if(!(b<r))return A.a(a,b)
q=a.charCodeAt(b)}else break}if((s>3?s-3:s)===2){if(q!==51)break;++b;--s
if(b===c)break
if(!(b<r))return A.a(a,b)
q=a.charCodeAt(b)}if((q|32)!==100)break;++b;--s
if(b===c)break}if(b!==c)throw A.e(A.O("Invalid padding character",a,b))
return-s-1},
zo(a,b,c){return new A.hp(a,b)},
Gh(a){return a.fG()},
F9(a,b){return new A.tn(a,[],A.Ik())},
Fa(a,b,c){var s,r=new A.as(""),q=A.F9(r,b)
q.eg(a)
s=r.a
return s.charCodeAt(0)==0?s:s},
FO(a){switch(a){case 65:return"Missing extension byte"
case 67:return"Unexpected extension byte"
case 69:return"Invalid UTF-8 byte"
case 71:return"Overlong encoding"
case 73:return"Out of unicode range"
case 75:return"Encoded surrogate"
case 77:return"Unfinished UTF-8 octet sequence"
default:return""}},
lx:function lx(a,b){this.a=a
this.b=b
this.c=null},
tm:function tm(a){this.a=a},
ly:function ly(a){this.a=a},
tW:function tW(){},
tV:function tV(){},
jg:function jg(){},
lP:function lP(){},
jh:function jh(a){this.a=a},
lO:function lO(){},
h3:function h3(a,b){this.a=a
this.b=b},
jm:function jm(){},
jo:function jo(){},
jn:function jn(){},
rR:function rR(){this.a=0},
jr:function jr(){},
ic:function ic(a,b){this.a=a
this.b=b
this.c=0},
cY:function cY(){},
bj:function bj(){},
ed:function ed(){},
hp:function hp(a,b){this.a=a
this.b=b},
jU:function jU(a,b){this.a=a
this.b=b},
jT:function jT(){},
jW:function jW(a){this.b=a},
jV:function jV(a){this.a=a},
to:function to(){},
tp:function tp(a,b){this.a=a
this.b=b},
tn:function tn(a,b,c){this.c=a
this.a=b
this.b=c},
jY:function jY(){},
k_:function k_(a){this.a=a},
jZ:function jZ(a,b){this.a=a
this.b=b},
ob:function ob(){},
kN:function kN(){},
kO:function kO(){},
tX:function tX(a){this.b=0
this.c=a},
hZ:function hZ(a){this.a=a},
dX:function dX(a){this.a=a
this.b=16
this.c=0},
IQ(a){return A.e4(a)},
cm(a,b){var s=A.ep(a,b)
if(s!=null)return s
throw A.e(A.O(a,null,null))},
Ix(a){var s=A.zF(a)
if(s!=null)return s
throw A.e(A.O("Invalid double",a,null))},
DE(a,b){a=A.aW(a,new Error())
if(a==null)a=A.bJ(a)
a.stack=b.p(0)
throw a},
af(a,b,c,d){var s,r=c?J.nK(a,d):J.nJ(a,d)
if(a!==0&&b!=null)for(s=0;s<r.length;++s)r[s]=b
return r},
DW(a,b,c){var s,r=A.d([],c.h("p<0>"))
for(s=J.x(a);s.k();)B.a.j(r,c.a(s.gn()))
r.$flags=1
return r},
T(a,b){var s,r
if(Array.isArray(a))return A.d(a.slice(0),b.h("p<0>"))
s=A.d([],b.h("p<0>"))
for(r=J.x(a);r.k();)B.a.j(s,r.gn())
return s},
xx(a,b){var s=A.DW(a,!1,b)
s.$flags=3
return s},
bv(a,b,c){var s,r,q,p,o
A.aU(b,"start")
s=c==null
r=!s
if(r){q=c-b
if(q<0)throw A.e(A.aH(c,b,null,"end",null))
if(q===0)return""}if(Array.isArray(a)){p=a
o=p.length
if(s)c=o
return A.zH(b>0||c<o?p.slice(b,c):p)}if(t.iT.b(a))return A.EE(a,b,c)
if(r)a=J.eU(a,c)
if(b>0)a=J.dx(a,b)
s=A.T(a,t.S)
return A.zH(s)},
EE(a,b,c){var s=a.length
if(b>=s)return""
return A.Ep(a,b,c==null||c>s?s:c)},
t(a,b,c,d){return new A.d5(a,A.xq(a,c,b,d,!1,""))},
IP(a,b){return a==null?b==null:a===b},
xH(a,b,c){var s=J.x(b)
if(!s.k())return a
if(c.length===0){do a+=A.B(s.gn())
while(s.k())}else{a+=A.B(s.gn())
while(s.k())a=a+c+A.B(s.gn())}return a},
EN(){var s,r,q=A.Ed()
if(q==null)throw A.e(A.aF("'Uri.base' is not supported"))
s=$.zZ
if(s!=null&&q===$.zY)return s
r=A.aP(q)
$.zZ=r
$.zY=q
return r},
FL(a,b,c,d){var s,r,q,p,o,n="0123456789ABCDEF"
if(c===B.j){s=$.Cq()
s=s.b.test(b)}else s=!1
if(s)return b
r=c.bj(b)
for(s=r.length,q=0,p="";q<s;++q){o=r[q]
if(o<128&&(u.f.charCodeAt(o)&a)!==0)p+=A.a7(o)
else p=d&&o===32?p+"+":p+"%"+n[o>>>4&15]+n[o&15]}return p.charCodeAt(0)==0?p:p},
EA(){return A.bi(new Error())},
DB(a,b,c,d,e,f){var s=A.Eq(a,b,c,d,e,f,0,0,!1)
return new A.e9(s==null?new A.n7(a,b,c,d,e,f,0,0).$0():s,0,!1)},
DC(a){var s=Math.abs(a),r=a<0?"-":""
if(s>=1000)return""+a
if(s>=100)return r+"0"+s
if(s>=10)return r+"00"+s
return r+"000"+s},
z9(a){if(a>=100)return""+a
if(a>=10)return"0"+a
return"00"+a},
jy(a){if(a>=10)return""+a
return"0"+a},
jE(a){if(typeof a=="number"||A.uB(a)||a==null)return J.cH(a)
if(typeof a=="string")return JSON.stringify(a)
return A.zG(a)},
xn(a,b){A.bQ(a,"error",t.K)
A.bQ(b,"stackTrace",t.l)
A.DE(a,b)},
jj(a){return new A.ji(a)},
aY(a,b){return new A.co(!1,null,b,a)},
dz(a,b,c){return new A.co(!0,a,b,c)},
dA(a,b,c){return a},
ko(a,b){return new A.dM(null,null,!0,a,b,"Value not in range")},
aH(a,b,c,d,e){return new A.dM(b,c,!0,a,d,"Invalid value")},
xD(a,b,c,d){if(a<b||a>c)throw A.e(A.aH(a,b,c,d,null))
return a},
zI(a,b){var s=b.a.length
return A.zh(a,s,b,null,null)},
bc(a,b,c){if(0>a||a>c)throw A.e(A.aH(a,0,c,"start",null))
if(b!=null){if(a>b||b>c)throw A.e(A.aH(b,a,c,"end",null))
return b}return c},
aU(a,b){if(a<0)throw A.e(A.aH(a,0,null,b,null))
return a},
zg(a,b,c,d,e){var s=e==null?b.a.length:e
return new A.hh(s,!0,a,c,"Index out of range")},
jL(a,b,c,d,e){return new A.hh(b,!0,a,e,"Index out of range")},
zh(a,b,c,d,e){if(0>a||a>=b)throw A.e(A.jL(a,b,c,d,"index"))
return a},
aF(a){return new A.hY(a)},
zW(a){return new A.kI(a)},
be(a){return new A.cy(a)},
av(a){return new A.jv(a)},
O(a,b,c){return new A.K(a,b,c)},
zj(a,b,c){if(a<=0)return new A.d1(c.h("d1<0>"))
if(b==null){if(!c.h("0(b)").b(A.Bl()))throw A.e(A.aY("Generator must be supplied or element type must allow integers","generator"))
b=A.Bl()}return new A.il(a,b,c.h("il<0>"))},
DN(a,b,c){var s,r
if(A.yt(a)){if(b==="("&&c===")")return"(...)"
return b+"..."+c}s=A.d([],t.s)
B.a.j($.c5,a)
try{A.GR(a,s)}finally{if(0>=$.c5.length)return A.a($.c5,-1)
$.c5.pop()}r=A.xH(b,t.tY.a(s),", ")+c
return r.charCodeAt(0)==0?r:r},
nI(a,b,c){var s,r
if(A.yt(a))return b+"..."+c
s=new A.as(b)
B.a.j($.c5,a)
try{r=s
r.a=A.xH(r.a,a,", ")}finally{if(0>=$.c5.length)return A.a($.c5,-1)
$.c5.pop()}s.a+=c
r=s.a
return r.charCodeAt(0)==0?r:r},
F8(a){return A.q(a)},
GR(a,b){var s,r,q,p,o,n,m,l=a.gu(a),k=0,j=0
for(;;){if(!(k<80||j<3))break
if(!l.k())return
s=A.B(l.gn())
B.a.j(b,s)
k+=s.length+2;++j}if(!l.k()){if(j<=5)return
if(0>=b.length)return A.a(b,-1)
r=b.pop()
if(0>=b.length)return A.a(b,-1)
q=b.pop()}else{p=l.gn();++j
if(!l.k()){if(j<=4){B.a.j(b,A.B(p))
return}r=A.B(p)
if(0>=b.length)return A.a(b,-1)
q=b.pop()
k+=r.length+2}else{o=l.gn();++j
for(;l.k();p=o,o=n){n=l.gn();++j
if(j>100){for(;;){if(!(k>75&&j>3))break
if(0>=b.length)return A.a(b,-1)
k-=b.pop().length+2;--j}B.a.j(b,"...")
return}}q=A.B(p)
r=A.B(o)
k+=r.length+q.length+4}}if(j>b.length+2){k+=5
m="..."}else m=null
for(;;){if(!(k>80&&b.length>3))break
if(0>=b.length)return A.a(b,-1)
k-=b.pop().length+2
if(m==null){k+=5
m="..."}}if(m!=null)B.a.j(b,m)
B.a.j(b,q)
B.a.j(b,r)},
zu(a,b,c,d,e){return new A.e7(a,b.h("@<0>").t(c).t(d).t(e).h("e7<1,2,3,4>"))},
Ji(a){var s=A.BE(a)
if(s!=null)return s
throw A.e(A.O(a,null,null))},
BE(a){var s=B.b.Z(a),r=A.ep(s,null)
return r==null?A.zF(s):r},
bt(a,b,c,d){var s
if(B.i===c){s=J.bB(a)
b=J.bB(b)
return A.pK(A.dd(A.dd($.mC(),s),b))}if(B.i===d){s=J.bB(a)
b=J.bB(b)
c=J.bB(c)
return A.pK(A.dd(A.dd(A.dd($.mC(),s),b),c))}s=J.bB(a)
b=J.bB(b)
c=J.bB(c)
d=J.bB(d)
d=A.pK(A.dd(A.dd(A.dd(A.dd($.mC(),s),b),c),d))
return d},
zz(a){var s,r,q=$.mC()
for(s=a.length,r=0;r<a.length;a.length===s||(0,A.o)(a),++r)q=A.dd(q,J.bB(a[r]))
return A.pK(q)},
AF(a,b){return 65536+((a&1023)<<10)+(b&1023)},
aP(a5){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3=null,a4=a5.length
if(a4>=5){if(4>=a4)return A.a(a5,4)
s=((a5.charCodeAt(4)^58)*3|a5.charCodeAt(0)^100|a5.charCodeAt(1)^97|a5.charCodeAt(2)^116|a5.charCodeAt(3)^97)>>>0
if(s===0)return A.zX(a4<a4?B.b.v(a5,0,a4):a5,5,a3).gjP()
else if(s===32)return A.zX(B.b.v(a5,5,a4),0,a3).gjP()}r=A.af(8,0,!1,t.S)
B.a.m(r,0,0)
B.a.m(r,1,-1)
B.a.m(r,2,-1)
B.a.m(r,7,-1)
B.a.m(r,3,0)
B.a.m(r,4,0)
B.a.m(r,5,a4)
B.a.m(r,6,a4)
if(A.B0(a5,0,a4,0,r)>=14)B.a.m(r,7,a4)
q=r[1]
if(q>=0)if(A.B0(a5,0,q,20,r)===20)r[7]=q
p=r[2]+1
o=r[3]
n=r[4]
m=r[5]
l=r[6]
if(l<m)m=l
if(n<p)n=m
else if(n<=q)n=q+1
if(o<p)o=n
k=r[7]<0
j=a3
if(k){k=!1
if(!(p>q+3)){i=o>0
if(!(i&&o+1===n)){if(!B.b.aa(a5,"\\",n))if(p>0)h=B.b.aa(a5,"\\",p-1)||B.b.aa(a5,"\\",p-2)
else h=!1
else h=!0
if(!h){if(!(m<a4&&m===n+2&&B.b.aa(a5,"..",n)))h=m>n+2&&B.b.aa(a5,"/..",m-3)
else h=!0
if(!h)if(q===4){if(B.b.aa(a5,"file",0)){if(p<=0){if(!B.b.aa(a5,"/",n)){g="file:///"
s=3}else{g="file://"
s=2}a5=g+B.b.v(a5,n,a4)
m+=s
l+=s
a4=a5.length
p=7
o=7
n=7}else if(n===m){++l
f=m+1
a5=B.b.bo(a5,n,m,"/");++a4
m=f}j="file"}else if(B.b.aa(a5,"http",0)){if(i&&o+3===n&&B.b.aa(a5,"80",o+1)){l-=3
e=n-3
m-=3
a5=B.b.bo(a5,o,n,"")
a4-=3
n=e}j="http"}}else if(q===5&&B.b.aa(a5,"https",0)){if(i&&o+4===n&&B.b.aa(a5,"443",o+1)){l-=4
e=n-4
m-=4
a5=B.b.bo(a5,o,n,"")
a4-=3
n=e}j="https"}k=!h}}}}if(k)return new A.ci(a4<a5.length?B.b.v(a5,0,a4):a5,q,p,o,n,m,l,j)
if(j==null)if(q>0)j=A.y2(a5,0,q)
else{if(q===0)A.fM(a5,0,"Invalid empty scheme")
j=""}d=a3
if(p>0){c=q+3
b=c<p?A.FG(a5,c,p-1):""
a=A.FD(a5,p,o,!1)
i=o+1
if(i<n){a0=A.ep(B.b.v(a5,i,n),a3)
d=A.y1(a0==null?A.l(A.O("Invalid port",a5,i)):a0,j)}}else{a=a3
b=""}a1=A.FE(a5,n,m,a3,j,a!=null)
a2=m<l?A.FF(a5,m+1,l,a3):a3
return A.lR(j,b,a,d,a1,a2,l<a4?A.FC(a5,l+1,a4):a3)},
EO(a){A.n(a)
return A.FK(a,0,a.length,B.j,!1)},
kK(a,b,c){throw A.e(A.O("Illegal IPv4 address, "+a,b,c))},
EK(a,b,c,d,e){var s,r,q,p,o,n,m,l,k,j="invalid character"
for(s=a.length,r=b,q=r,p=0,o=0;;){if(q>=c)n=0
else{if(!(q>=0&&q<s))return A.a(a,q)
n=a.charCodeAt(q)}m=n^48
if(m<=9){if(o!==0||q===r){o=o*10+m
if(o<=255){++q
continue}A.kK("each part must be in the range 0..255",a,r)}A.kK("parts must not have leading zeros",a,r)}if(q===r){if(q===c)break
A.kK(j,a,q)}l=p+1
k=e+p
d.$flags&2&&A.f(d)
if(!(k<16))return A.a(d,k)
d[k]=o
if(n===46){if(l<4){++q
p=l
r=q
o=0
continue}break}if(q===c){if(l===4)return
break}A.kK(j,a,q)
p=l}A.kK("IPv4 address should contain exactly 4 parts",a,q)},
EL(a,b,c){var s
if(b===c)throw A.e(A.O("Empty IP address",a,b))
if(!(b>=0&&b<a.length))return A.a(a,b)
if(a.charCodeAt(b)===118){s=A.EM(a,b,c)
if(s!=null)throw A.e(s)
return!1}A.A_(a,b,c)
return!0},
EM(a,b,c){var s,r,q,p,o,n="Missing hex-digit in IPvFuture address",m=u.f;++b
for(s=a.length,r=b;;r=q){if(r<c){q=r+1
if(!(r>=0&&r<s))return A.a(a,r)
p=a.charCodeAt(r)
if((p^48)<=9)continue
o=p|32
if(o>=97&&o<=102)continue
if(p===46){if(q-1===b)return new A.K(n,a,q)
r=q
break}return new A.K("Unexpected character",a,q-1)}if(r-1===b)return new A.K(n,a,r)
return new A.K("Missing '.' in IPvFuture address",a,r)}if(r===c)return new A.K("Missing address in IPvFuture address, host, cursor",null,null)
for(;;){if(!(r>=0&&r<s))return A.a(a,r)
p=a.charCodeAt(r)
if(!(p<128))return A.a(m,p)
if((m.charCodeAt(p)&16)!==0){++r
if(r<c)continue
return null}return new A.K("Invalid IPvFuture address character",a,r)}},
A_(a2,a3,a4){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0="an address must contain at most 8 parts",a1=new A.qq(a2)
if(a4-a3<2)a1.$2("address is too short",null)
s=new Uint8Array(16)
r=a2.length
if(!(a3>=0&&a3<r))return A.a(a2,a3)
q=-1
p=0
if(a2.charCodeAt(a3)===58){o=a3+1
if(!(o<r))return A.a(a2,o)
if(a2.charCodeAt(o)===58){n=a3+2
m=n
q=0
p=1}else{a1.$2("invalid start colon",a3)
n=a3
m=n}}else{n=a3
m=n}for(l=0,k=!0;;){if(n>=a4)j=0
else{if(!(n<r))return A.a(a2,n)
j=a2.charCodeAt(n)}A:{i=j^48
if(i<=9)h=i
else{g=j|32
if(g>=97&&g<=102)h=g-87
else break A
k=!1}if(n<m+4){l=l*16+h;++n
continue}a1.$2("an IPv6 part can contain a maximum of 4 hex digits",m)}if(n>m){if(j===46){if(k){if(p<=6){A.EK(a2,m,a4,s,p*2)
p+=2
n=a4
break}a1.$2(a0,m)}break}o=p*2
f=B.c.K(l,8)
if(!(o<16))return A.a(s,o)
s[o]=f;++o
if(!(o<16))return A.a(s,o)
s[o]=l&255;++p
if(j===58){if(p<8){++n
m=n
l=0
k=!0
continue}a1.$2(a0,n)}break}if(j===58){if(q<0){e=p+1;++n
q=p
p=e
m=n
continue}a1.$2("only one wildcard `::` is allowed",n)}if(q!==p-1)a1.$2("missing part",n)
break}if(n<a4)a1.$2("invalid character",n)
if(p<8){if(q<0)a1.$2("an address without a wildcard must contain exactly 8 parts",a4)
d=q+1
c=p-d
if(c>0){b=d*2
a=16-c*2
B.d.N(s,a,16,s,b)
B.d.R(s,b,a,0)}}return s},
lR(a,b,c,d,e,f,g){return new A.iZ(a,b,c,d,e,f,g)},
Ap(a){if(a==="http")return 80
if(a==="https")return 443
return 0},
fM(a,b,c){throw A.e(A.O(c,a,b))},
y1(a,b){if(a!=null&&a===A.Ap(b))return null
return a},
FD(a,b,c,d){var s,r,q,p,o,n,m,l,k
if(a==null)return null
if(b===c)return""
s=a.length
if(!(b>=0&&b<s))return A.a(a,b)
if(a.charCodeAt(b)===91){r=c-1
if(!(r>=0&&r<s))return A.a(a,r)
if(a.charCodeAt(r)!==93)A.fM(a,b,"Missing end `]` to match `[` in host")
q=b+1
if(!(q<s))return A.a(a,q)
p=""
if(a.charCodeAt(q)!==118){o=A.FA(a,q,r)
if(o<r){n=o+1
p=A.Av(a,B.b.aa(a,"25",n)?o+3:n,r,"%25")}}else o=r
m=A.EL(a,q,o)
l=B.b.v(a,q,o)
return"["+(m?l.toLowerCase():l)+p+"]"}for(k=b;k<c;++k){if(!(k<s))return A.a(a,k)
if(a.charCodeAt(k)===58){o=B.b.b9(a,"%",b)
o=o>=b&&o<c?o:c
if(o<c){n=o+1
p=A.Av(a,B.b.aa(a,"25",n)?o+3:n,c,"%25")}else p=""
A.A_(a,b,o)
return"["+B.b.v(a,b,o)+p+"]"}}return A.FI(a,b,c)},
FA(a,b,c){var s=B.b.b9(a,"%",b)
return s>=b&&s<c?s:c},
Av(a,b,c,d){var s,r,q,p,o,n,m,l,k,j,i,h=d!==""?new A.as(d):null
for(s=a.length,r=b,q=r,p=!0;r<c;){if(!(r>=0&&r<s))return A.a(a,r)
o=a.charCodeAt(r)
if(o===37){n=A.y3(a,r,!0)
m=n==null
if(m&&p){r+=3
continue}if(h==null)h=new A.as("")
l=h.a+=B.b.v(a,q,r)
if(m)n=B.b.v(a,r,r+3)
else if(n==="%")A.fM(a,r,"ZoneID should not contain % anymore")
h.a=l+n
r+=3
q=r
p=!0}else if(o<127&&(u.f.charCodeAt(o)&1)!==0){if(p&&65<=o&&90>=o){if(h==null)h=new A.as("")
if(q<r){h.a+=B.b.v(a,q,r)
q=r}p=!1}++r}else{k=1
if((o&64512)===55296&&r+1<c){m=r+1
if(!(m<s))return A.a(a,m)
j=a.charCodeAt(m)
if((j&64512)===56320){o=65536+((o&1023)<<10)+(j&1023)
k=2}}i=B.b.v(a,q,r)
if(h==null){h=new A.as("")
m=h}else m=h
m.a+=i
l=A.y0(o)
m.a+=l
r+=k
q=r}}if(h==null)return B.b.v(a,b,c)
if(q<c){i=B.b.v(a,q,c)
h.a+=i}s=h.a
return s.charCodeAt(0)==0?s:s},
FI(a,b,c){var s,r,q,p,o,n,m,l,k,j,i,h,g=u.f
for(s=a.length,r=b,q=r,p=null,o=!0;r<c;){if(!(r>=0&&r<s))return A.a(a,r)
n=a.charCodeAt(r)
if(n===37){m=A.y3(a,r,!0)
l=m==null
if(l&&o){r+=3
continue}if(p==null)p=new A.as("")
k=B.b.v(a,q,r)
if(!o)k=k.toLowerCase()
j=p.a+=k
i=3
if(l)m=B.b.v(a,r,r+3)
else if(m==="%"){m="%25"
i=1}p.a=j+m
r+=i
q=r
o=!0}else if(n<127&&(g.charCodeAt(n)&32)!==0){if(o&&65<=n&&90>=n){if(p==null)p=new A.as("")
if(q<r){p.a+=B.b.v(a,q,r)
q=r}o=!1}++r}else if(n<=93&&(g.charCodeAt(n)&1024)!==0)A.fM(a,r,"Invalid character")
else{i=1
if((n&64512)===55296&&r+1<c){l=r+1
if(!(l<s))return A.a(a,l)
h=a.charCodeAt(l)
if((h&64512)===56320){n=65536+((n&1023)<<10)+(h&1023)
i=2}}k=B.b.v(a,q,r)
if(!o)k=k.toLowerCase()
if(p==null){p=new A.as("")
l=p}else l=p
l.a+=k
j=A.y0(n)
l.a+=j
r+=i
q=r}}if(p==null)return B.b.v(a,b,c)
if(q<c){k=B.b.v(a,q,c)
if(!o)k=k.toLowerCase()
p.a+=k}s=p.a
return s.charCodeAt(0)==0?s:s},
y2(a,b,c){var s,r,q,p
if(b===c)return""
s=a.length
if(!(b<s))return A.a(a,b)
if(!A.Ar(a.charCodeAt(b)))A.fM(a,b,"Scheme not starting with alphabetic character")
for(r=b,q=!1;r<c;++r){if(!(r<s))return A.a(a,r)
p=a.charCodeAt(r)
if(!(p<128&&(u.f.charCodeAt(p)&8)!==0))A.fM(a,r,"Illegal scheme character")
if(65<=p&&p<=90)q=!0}a=B.b.v(a,b,c)
return A.Fz(q?a.toLowerCase():a)},
Fz(a){if(a==="http")return"http"
if(a==="file")return"file"
if(a==="https")return"https"
if(a==="package")return"package"
return a},
FG(a,b,c){if(a==null)return""
return A.j_(a,b,c,16,!1,!1)},
FE(a,b,c,d,e,f){var s,r=e==="file",q=r||f
if(a==null)return r?"/":""
else s=A.j_(a,b,c,128,!0,!0)
if(s.length===0){if(r)return"/"}else if(q&&!B.b.J(s,"/"))s="/"+s
return A.FH(s,e,f)},
FH(a,b,c){var s=b.length===0
if(s&&!c&&!B.b.J(a,"/")&&!B.b.J(a,"\\"))return A.Au(a,!s||c)
return A.fN(a)},
FF(a,b,c,d){if(a!=null)return A.j_(a,b,c,256,!0,!1)
return null},
FC(a,b,c){if(a==null)return null
return A.j_(a,b,c,256,!0,!1)},
y3(a,b,c){var s,r,q,p,o,n,m=u.f,l=b+2,k=a.length
if(l>=k)return"%"
s=b+1
if(!(s>=0&&s<k))return A.a(a,s)
r=a.charCodeAt(s)
if(!(l>=0))return A.a(a,l)
q=a.charCodeAt(l)
p=A.vX(r)
o=A.vX(q)
if(p<0||o<0)return"%"
n=p*16+o
if(n<127){if(!(n>=0))return A.a(m,n)
l=(m.charCodeAt(n)&1)!==0}else l=!1
if(l)return A.a7(c&&65<=n&&90>=n?(n|32)>>>0:n)
if(r>=97||q>=97)return B.b.v(a,b,b+3).toUpperCase()
return null},
y0(a){var s,r,q,p,o,n,m,l,k="0123456789ABCDEF"
if(a<=127){s=new Uint8Array(3)
s[0]=37
r=a>>>4
if(!(r<16))return A.a(k,r)
s[1]=k.charCodeAt(r)
s[2]=k.charCodeAt(a&15)}else{if(a>2047)if(a>65535){q=240
p=4}else{q=224
p=3}else{q=192
p=2}r=3*p
s=new Uint8Array(r)
for(o=0;--p,p>=0;q=128){n=B.c.cT(a,6*p)&63|q
if(!(o<r))return A.a(s,o)
s[o]=37
m=o+1
l=n>>>4
if(!(l<16))return A.a(k,l)
if(!(m<r))return A.a(s,m)
s[m]=k.charCodeAt(l)
l=o+2
if(!(l<r))return A.a(s,l)
s[l]=k.charCodeAt(n&15)
o+=3}}return A.bv(s,0,null)},
j_(a,b,c,d,e,f){var s=A.At(a,b,c,d,e,f)
return s==null?B.b.v(a,b,c):s},
At(a,b,c,d,e,f){var s,r,q,p,o,n,m,l,k,j,i=null,h=u.f
for(s=!e,r=a.length,q=b,p=q,o=i;q<c;){if(!(q>=0&&q<r))return A.a(a,q)
n=a.charCodeAt(q)
if(n<127&&(h.charCodeAt(n)&d)!==0)++q
else{m=1
if(n===37){l=A.y3(a,q,!1)
if(l==null){q+=3
continue}if("%"===l)l="%25"
else m=3}else if(n===92&&f)l="/"
else if(s&&n<=93&&(h.charCodeAt(n)&1024)!==0){A.fM(a,q,"Invalid character")
m=i
l=m}else{if((n&64512)===55296){k=q+1
if(k<c){if(!(k<r))return A.a(a,k)
j=a.charCodeAt(k)
if((j&64512)===56320){n=65536+((n&1023)<<10)+(j&1023)
m=2}}}l=A.y0(n)}if(o==null){o=new A.as("")
k=o}else k=o
k.a=(k.a+=B.b.v(a,p,q))+l
if(typeof m!=="number")return A.ab(m)
q+=m
p=q}}if(o==null)return i
if(p<c){s=B.b.v(a,p,c)
o.a+=s}s=o.a
return s.charCodeAt(0)==0?s:s},
As(a){if(B.b.J(a,"."))return!0
return B.b.aT(a,"/.")!==-1},
fN(a){var s,r,q,p,o,n,m
if(!A.As(a))return a
s=A.d([],t.s)
for(r=a.split("/"),q=r.length,p=!1,o=0;o<q;++o){n=r[o]
if(n===".."){m=s.length
if(m!==0){if(0>=m)return A.a(s,-1)
s.pop()
if(s.length===0)B.a.j(s,"")}p=!0}else{p="."===n
if(!p)B.a.j(s,n)}}if(p)B.a.j(s,"")
return B.a.T(s,"/")},
Au(a,b){var s,r,q,p,o,n
if(!A.As(a))return!b?A.Aq(a):a
s=A.d([],t.s)
for(r=a.split("/"),q=r.length,p=!1,o=0;o<q;++o){n=r[o]
if(".."===n){if(s.length!==0&&B.a.gD(s)!==".."){if(0>=s.length)return A.a(s,-1)
s.pop()}else B.a.j(s,"..")
p=!0}else{p="."===n
if(!p)B.a.j(s,n.length===0&&s.length===0?"./":n)}}if(s.length===0)return"./"
if(p)B.a.j(s,"")
if(!b){if(0>=s.length)return A.a(s,0)
B.a.m(s,0,A.Aq(s[0]))}return B.a.T(s,"/")},
Aq(a){var s,r,q,p=u.f,o=a.length
if(o>=2&&A.Ar(a.charCodeAt(0)))for(s=1;s<o;++s){r=a.charCodeAt(s)
if(r===58)return B.b.v(a,0,s)+"%3A"+B.b.L(a,s+1)
if(r<=127){if(!(r<128))return A.a(p,r)
q=(p.charCodeAt(r)&8)===0}else q=!0
if(q)break}return a},
FJ(a,b){if(a.pk("package")&&a.c==null)return A.B3(b,0,b.length)
return-1},
FB(a,b){var s,r,q,p,o
for(s=a.length,r=0,q=0;q<2;++q){p=b+q
if(!(p<s))return A.a(a,p)
o=a.charCodeAt(p)
if(48<=o&&o<=57)r=r*16+o-48
else{o|=32
if(97<=o&&o<=102)r=r*16+o-87
else throw A.e(A.aY("Invalid URL encoding",null))}}return r},
FK(a,b,c,d,e){var s,r,q,p,o=a.length,n=b
for(;;){if(!(n<c)){s=!0
break}if(!(n<o))return A.a(a,n)
r=a.charCodeAt(n)
if(r<=127)q=r===37
else q=!0
if(q){s=!1
break}++n}if(s)if(B.j===d)return B.b.v(a,b,c)
else p=new A.bM(B.b.v(a,b,c))
else{p=A.d([],t.t)
for(n=b;n<c;++n){if(!(n<o))return A.a(a,n)
r=a.charCodeAt(n)
if(r>127)throw A.e(A.aY("Illegal percent encoding in URI",null))
if(r===37){if(n+3>o)throw A.e(A.aY("Truncated URI",null))
B.a.j(p,A.FB(a,n+1))
n+=2}else B.a.j(p,r)}}return d.a3(p)},
Ar(a){var s=a|32
return 97<=s&&s<=122},
zX(a,b,c){var s,r,q,p,o,n,m,l,k="Invalid MIME type",j=A.d([b-1],t.t)
for(s=a.length,r=b,q=-1,p=null;r<s;++r){p=a.charCodeAt(r)
if(p===44||p===59)break
if(p===47){if(q<0){q=r
continue}throw A.e(A.O(k,a,r))}}if(q<0&&r>b)throw A.e(A.O(k,a,r))
while(p!==44){B.a.j(j,r);++r
for(o=-1;r<s;++r){if(!(r>=0))return A.a(a,r)
p=a.charCodeAt(r)
if(p===61){if(o<0)o=r}else if(p===59||p===44)break}if(o>=0)B.a.j(j,o)
else{n=B.a.gD(j)
if(p!==44||r!==n+7||!B.b.aa(a,"base64",n+1))throw A.e(A.O("Expecting '='",a,r))
break}}B.a.j(j,r)
m=r+1
if((j.length&1)===1)a=B.bS.ps(a,m,s)
else{l=A.At(a,m,s,256,!0,!1)
if(l!=null)a=B.b.bo(a,m,s,l)}return new A.qp(a,j,c)},
B0(a,b,c,d,e){var s,r,q,p,o,n='\xe1\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\xe1\xe1\xe1\x01\xe1\xe1\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\xe1\xe3\xe1\xe1\x01\xe1\x01\xe1\xcd\x01\xe1\x01\x01\x01\x01\x01\x01\x01\x01\x0e\x03\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01"\x01\xe1\x01\xe1\xac\xe1\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\xe1\xe1\xe1\x01\xe1\xe1\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\xe1\xea\xe1\xe1\x01\xe1\x01\xe1\xcd\x01\xe1\x01\x01\x01\x01\x01\x01\x01\x01\x01\n\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01"\x01\xe1\x01\xe1\xac\xeb\x8b\x8b\x8b\x8b\x8b\x8b\x8b\x8b\x8b\x8b\x8b\x8b\x8b\x8b\x8b\x8b\x8b\x8b\x8b\x8b\x8b\x8b\x8b\x8b\x8b\x8b\xeb\xeb\xeb\x8b\xeb\xeb\x8b\x8b\x8b\x8b\x8b\x8b\x8b\x8b\x8b\x8b\x8b\x8b\x8b\x8b\x8b\x8b\x8b\x8b\x8b\x8b\x8b\x8b\x8b\x8b\x8b\x8b\xeb\x83\xeb\xeb\x8b\xeb\x8b\xeb\xcd\x8b\xeb\x8b\x8b\x8b\x8b\x8b\x8b\x8b\x8b\x92\x83\x8b\x8b\x8b\x8b\x8b\x8b\x8b\x8b\x8b\x8b\xeb\x8b\xeb\x8b\xeb\xac\xeb\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\xeb\xeb\xeb\v\xeb\xeb\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\xebD\xeb\xeb\v\xeb\v\xeb\xcd\v\xeb\v\v\v\v\v\v\v\v\x12D\v\v\v\v\v\v\v\v\v\v\xeb\v\xeb\v\xeb\xac\xe5\x05\x05\x05\x05\x05\x05\x05\x05\x05\x05\x05\x05\x05\x05\x05\x05\x05\x05\x05\x05\x05\x05\x05\x05\x05\x05\xe5\xe5\xe5\x05\xe5D\xe5\xe5\xe5\xe5\xe5\xe5\xe5\xe5\xe5\xe5\xe5\xe5\xe5\xe5\xe5\xe5\xe5\xe5\xe5\xe5\xe5\xe5\xe5\xe5\xe5\xe5\xe8\x8a\xe5\xe5\x05\xe5\x05\xe5\xcd\x05\xe5\x05\x05\x05\x05\x05\x05\x05\x05\x05\x8a\x05\x05\x05\x05\x05\x05\x05\x05\x05\x05f\x05\xe5\x05\xe5\xac\xe5\x05\x05\x05\x05\x05\x05\x05\x05\x05\x05\x05\x05\x05\x05\x05\x05\x05\x05\x05\x05\x05\x05\x05\x05\x05\x05\xe5\xe5\xe5\x05\xe5D\xe5\xe5\xe5\xe5\xe5\xe5\xe5\xe5\xe5\xe5\xe5\xe5\xe5\xe5\xe5\xe5\xe5\xe5\xe5\xe5\xe5\xe5\xe5\xe5\xe5\xe5\xe5\x8a\xe5\xe5\x05\xe5\x05\xe5\xcd\x05\xe5\x05\x05\x05\x05\x05\x05\x05\x05\x05\x8a\x05\x05\x05\x05\x05\x05\x05\x05\x05\x05f\x05\xe5\x05\xe5\xac\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7D\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\x8a\xe7\xe7\xe7\xe7\xe7\xe7\xcd\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\x8a\xe7\x07\x07\x07\x07\x07\x07\x07\x07\x07\xe7\xe7\xe7\xe7\xe7\xac\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7D\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\x8a\xe7\xe7\xe7\xe7\xe7\xe7\xcd\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\xe7\x8a\x07\x07\x07\x07\x07\x07\x07\x07\x07\x07\xe7\xe7\xe7\xe7\xe7\xac\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\x05\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\b\xeb\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\xeb\xeb\xeb\v\xeb\xeb\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\xeb\xea\xeb\xeb\v\xeb\v\xeb\xcd\v\xeb\v\v\v\v\v\v\v\v\x10\xea\v\v\v\v\v\v\v\v\v\v\xeb\v\xeb\v\xeb\xac\xeb\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\xeb\xeb\xeb\v\xeb\xeb\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\xeb\xea\xeb\xeb\v\xeb\v\xeb\xcd\v\xeb\v\v\v\v\v\v\v\v\x12\n\v\v\v\v\v\v\v\v\v\v\xeb\v\xeb\v\xeb\xac\xeb\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\xeb\xeb\xeb\v\xeb\xeb\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\xeb\xea\xeb\xeb\v\xeb\v\xeb\xcd\v\xeb\v\v\v\v\v\v\v\v\v\n\v\v\v\v\v\v\v\v\v\v\xeb\v\xeb\v\xeb\xac\xec\f\f\f\f\f\f\f\f\f\f\f\f\f\f\f\f\f\f\f\f\f\f\f\f\f\f\xec\xec\xec\f\xec\xec\f\f\f\f\f\f\f\f\f\f\f\f\f\f\f\f\f\f\f\f\f\f\f\f\f\f\xec\xec\xec\xec\f\xec\f\xec\xcd\f\xec\f\f\f\f\f\f\f\f\f\xec\f\f\f\f\f\f\f\f\f\f\xec\f\xec\f\xec\f\xed\r\r\r\r\r\r\r\r\r\r\r\r\r\r\r\r\r\r\r\r\r\r\r\r\r\r\xed\xed\xed\r\xed\xed\r\r\r\r\r\r\r\r\r\r\r\r\r\r\r\r\r\r\r\r\r\r\r\r\r\r\xed\xed\xed\xed\r\xed\r\xed\xed\r\xed\r\r\r\r\r\r\r\r\r\xed\r\r\r\r\r\r\r\r\r\r\xed\r\xed\r\xed\r\xe1\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\xe1\xe1\xe1\x01\xe1\xe1\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\xe1\xea\xe1\xe1\x01\xe1\x01\xe1\xcd\x01\xe1\x01\x01\x01\x01\x01\x01\x01\x01\x0f\xea\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01"\x01\xe1\x01\xe1\xac\xe1\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\xe1\xe1\xe1\x01\xe1\xe1\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01\xe1\xe9\xe1\xe1\x01\xe1\x01\xe1\xcd\x01\xe1\x01\x01\x01\x01\x01\x01\x01\x01\x01\t\x01\x01\x01\x01\x01\x01\x01\x01\x01\x01"\x01\xe1\x01\xe1\xac\xeb\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\xeb\xeb\xeb\v\xeb\xeb\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\xeb\xea\xeb\xeb\v\xeb\v\xeb\xcd\v\xeb\v\v\v\v\v\v\v\v\x11\xea\v\v\v\v\v\v\v\v\v\v\xeb\v\xeb\v\xeb\xac\xeb\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\xeb\xeb\xeb\v\xeb\xeb\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\xeb\xe9\xeb\xeb\v\xeb\v\xeb\xcd\v\xeb\v\v\v\v\v\v\v\v\v\t\v\v\v\v\v\v\v\v\v\v\xeb\v\xeb\v\xeb\xac\xeb\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\xeb\xeb\xeb\v\xeb\xeb\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\xeb\xea\xeb\xeb\v\xeb\v\xeb\xcd\v\xeb\v\v\v\v\v\v\v\v\x13\xea\v\v\v\v\v\v\v\v\v\v\xeb\v\xeb\v\xeb\xac\xeb\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\xeb\xeb\xeb\v\xeb\xeb\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\v\xeb\xea\xeb\xeb\v\xeb\v\xeb\xcd\v\xeb\v\v\v\v\v\v\v\v\v\xea\v\v\v\v\v\v\v\v\v\v\xeb\v\xeb\v\xeb\xac\xf5\x15\x15\x15\x15\x15\x15\x15\x15\x15\x15\x15\x15\x15\x15\x15\x15\x15\x15\x15\x15\x15\x15\x15\x15\x15\x15\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\x15\x15\x15\x15\x15\x15\x15\x15\x15\x15\x15\x15\x15\x15\x15\x15\x15\x15\x15\x15\x15\x15\x15\x15\x15\x15\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\xf5\x15\xf5\x15\x15\xf5\x15\x15\x15\x15\x15\x15\x15\x15\x15\x15\xf5\xf5\xf5\xf5\xf5\xf5'
for(s=a.length,r=b;r<c;++r){if(!(r<s))return A.a(a,r)
q=a.charCodeAt(r)^96
if(q>95)q=31
p=d*96+q
if(!(p<2112))return A.a(n,p)
o=n.charCodeAt(p)
d=o&31
B.a.m(e,o>>>5,r)}return d},
Ah(a){if(a.b===7&&B.b.J(a.a,"package")&&a.c<=0)return A.B3(a.a,a.e,a.f)
return-1},
B3(a,b,c){var s,r,q,p
for(s=a.length,r=b,q=0;r<c;++r){if(!(r>=0&&r<s))return A.a(a,r)
p=a.charCodeAt(r)
if(p===47)return q!==0?r:-1
if(p===37||p===58)return-1
q|=p^46}return-1},
G9(a,b,c){var s,r,q,p,o,n,m,l
for(s=a.length,r=b.length,q=0,p=0;p<s;++p){o=c+p
if(!(o<r))return A.a(b,o)
n=b.charCodeAt(o)
m=a.charCodeAt(p)^n
if(m!==0){if(m===32){l=n|m
if(97<=l&&l<=122){q=32
continue}}return-1}}return q},
n7:function n7(a,b,c,d,e,f,g,h){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f
_.r=g
_.w=h},
e9:function e9(a,b,c){this.a=a
this.b=b
this.c=c},
ea:function ea(){},
t5:function t5(){},
aC:function aC(){},
ji:function ji(a){this.a=a},
de:function de(){},
co:function co(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
dM:function dM(a,b,c,d,e,f){var _=this
_.e=a
_.f=b
_.a=c
_.b=d
_.c=e
_.d=f},
hh:function hh(a,b,c,d,e){var _=this
_.f=a
_.a=b
_.b=c
_.c=d
_.d=e},
hY:function hY(a){this.a=a},
kI:function kI(a){this.a=a},
cy:function cy(a){this.a=a},
jv:function jv(a){this.a=a},
kf:function kf(){},
hT:function hT(){},
t6:function t6(a){this.a=a},
K:function K(a,b,c){this.a=a
this.b=b
this.c=c},
i:function i(){},
il:function il(a,b,c){this.a=a
this.b=b
this.$ti=c},
am:function am(a,b,c){this.a=a
this.b=b
this.$ti=c},
az:function az(){},
A:function A(){},
lM:function lM(){},
kz:function kz(){this.b=this.a=0},
aI:function aI(a){this.a=a},
fi:function fi(a){var _=this
_.a=a
_.c=_.b=0
_.d=-1},
as:function as(a){this.a=a},
qq:function qq(a){this.a=a},
iZ:function iZ(a,b,c,d,e,f,g){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f
_.r=g
_.y=_.x=_.w=$},
qp:function qp(a,b,c){this.a=a
this.b=b
this.c=c},
ci:function ci(a,b,c,d,e,f,g,h){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f
_.r=g
_.w=h
_.x=null},
ls:function ls(a,b,c,d,e,f,g){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f
_.r=g
_.y=_.x=_.w=$},
jF:function jF(a,b){this.a=a
this.$ti=b},
oF:function oF(a){this.a=a},
j4(a){var s
if(typeof a=="function")throw A.e(A.aY("Attempting to rewrap a JS function.",null))
s=function(b,c){return function(d){return b(c,d,arguments.length)}}(A.G5,a)
s[$.x3()]=a
return s},
G5(a,b,c){t.BO.a(a)
if(A.q(c)>=1)return a.$1(b)
return a.$0()},
G6(a,b,c,d,e){t.BO.a(a)
A.q(e)
if(e>=3)return a.$3(b,c,d)
if(e===2)return a.$2(b,c)
if(e===1)return a.$1(b)
return a.$0()},
AU(a){return a==null||A.uB(a)||typeof a=="number"||typeof a=="string"||t.kT.b(a)||t.p.b(a)||t.gJ.b(a)||t.EE.b(a)||t.ys.b(a)||t.fO.b(a)||t.Dd.b(a)||t.B.b(a)||t.cE.b(a)||t.l2.b(a)||t.yp.b(a)},
J8(a){if(A.AU(a))return a
return new A.wu(new A.ip(t.BT)).$1(a)},
yi(a,b,c,d){return d.a(a[b].apply(a,c))},
wP(a,b){var s=new A.U($.V,b.h("U<0>")),r=new A.cd(s,b.h("cd<0>"))
a.then(A.fS(new A.wQ(r,b),1),A.fS(new A.wR(r),1))
return s},
wu:function wu(a){this.a=a},
wQ:function wQ(a,b){this.a=a
this.b=b},
wR:function wR(a){this.a=a},
Du(a,b,c){return J.xb(a,b,c)},
aN(a,b,c){var s=a.BYTES_PER_ELEMENT
c=A.bc(b,c,B.c.aG(a.byteLength,s))
return J.xb(B.d.gA(a),a.byteOffset+b*s,(c-b)*s)},
aj(a,b,c){var s=a.BYTES_PER_ELEMENT
c=A.bc(b,c,B.c.aG(a.byteLength,s))
return J.cU(J.xc(a),a.byteOffset+b*s,(c-b)*s)},
bT(a,b,c){var s=a.BYTES_PER_ELEMENT,r=(A.bc(b,c,B.c.aG(a.byteLength,s))-b)*s
if(B.c.B(r,4)!==0)throw A.e(A.aY("The number of bytes to view must be a multiple of 4",null))
return J.D4(J.xc(a),a.byteOffset+b*s,B.c.I(r,4))},
jD:function jD(){},
jf:function jf(a,b){this.a=a
this.b=b},
yZ(a,b,c){var s=new A.aX(a,420,B.c.I(Date.now(),1000),!0)
s.ax=c
return s},
aX:function aX(a,b,c,d){var _=this
_.a=a
_.b=b
_.e=c
_.ay=_.ax=null
_.CW=d},
cZ:function cZ(a,b){this.a=a
this.b=b},
uo(a,b,c,a0){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d=a.length
if(d<5)return new A.aD(0,c,a0)
s=d-5
for(d=a.$flags|0,r=0;r<=s;){if((a[r]&254)!==232){++r
continue}q=b+r
p=q-a0
if(p>5)c=0
else for(o=0;o<p;++o)c=(c&119)<<1&255
n=r+4
m=a[n]
l=m!==0
if(!l||m===255){k=c>>>1
k=(23>>>(k&7)&1)!==0&&k<16}else k=!1
if(k){l=r+3
k=r+2
j=r+1
i=(m<<24|a[l]<<16|a[k]<<8|a[j])>>>0
for(h=c>>>1,g=c===0,f=q+5,e=null;;){e=i-f>>>0
if(g)break
if(!(h<8))return A.a(B.aQ,h)
o=B.aQ[h]
m=B.c.cT(e,24-o*8)&255
if(!(m===0||m===255))break
if(!(o<4))return A.a(B.aF,o)
i=(e^B.aF[o])>>>0}if(typeof e!=="number")return e.qi()
d&2&&A.f(a)
a[n]=~((e>>>24&1)-1)&255
a[l]=e>>>16&255
a[k]=e>>>8&255
a[j]=e&255
r+=5
c=0}else{c=(c|1)>>>0
if(!l||m===255)c=(c|16)>>>0;++r}a0=q}return new A.aD(r,c,a0)},
mS:function mS(a,b){this.a=a
this.b=b
this.c=0},
jq:function jq(a,b,c,d){var _=this
_.b=a
_.c=b
_.d=c
_.e=0
_.a=d},
n_:function n_(a){var _=this
_.a=a
_.d=_.c=0
_.e=!1},
Dq(){return new A.mM()},
mM:function mM(){var _=this
_.ax=_.at=_.as=_.Q=_.z=_.y=_.x=_.w=_.r=_.f=_.e=_.d=_.c=_.b=_.a=$
_.ay=0
_.ch=-1
_.cx=_.CW=0
_.fr=_.dy=_.dx=_.db=_.cy=$
_.fx=0},
mO:function mO(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
mN:function mN(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
jI:function jI(){},
zs(){var s,r=new Uint8Array(0),q=t.Bm,p=A.d([],q)
q=A.d([],q)
s=A.dL(768)
r=new A.od(new A.p_(r),p,q,s,B.an,new Uint8Array(0))
r.kD()
return r},
zt(a,b){var s=a.gl(a),r=s<b?s:b,q=new Uint8Array(r),p=a.ea(q,0,r)
return p===r?q:A.aj(q,0,p)},
od:function od(a,b,c,d,e,f){var _=this
_.a=a
_.b=2
_.c=0
_.d=3
_.e=5
_.f=0
_.r=b
_.x=_.w=$
_.y=c
_.Q=_.z=$
_.as=d
_.ay=_.ax=_.at=$
_.cy=_.cx=_.CW=_.ch=0
_.db=e
_.dx=f
_.fx=_.fr=_.dy=0
_.fy=!1
_.id=_.go=0},
bI:function bI(a,b){this.a=a
this.b=b},
lz:function lz(a,b){this.a=a
this.b=b},
t4:function t4(a,b){this.a=a
this.b=b},
dL(a){var s=new Uint16Array(a)
B.p.R(s,0,a,1024)
return new A.fh(s)},
fh:function fh(a){this.a=a},
p_:function p_(a){var _=this
_.a=4294967295
_.b=0
_.c=a
_.e=_.d=0},
qG:function qG(a,b,c,d,e){var _=this
_.a=a
_.b=b
_.c=0
_.e=c
_.f=0
_.r=null
_.w=d
_.y=_.x=!0
_.Q=_.z=null
_.as=0
_.at=!1
_.ax=0
_.ay=e},
lT:function lT(a,b){this.a=a
this.b=b},
rf:function rf(a,b,c,d,e,f,g){var _=this
_.b=a
_.c=b
_.d=c
_.e=d
_.w=_.r=_.f=0
_.x=e
_.y=f
_.a=g},
EP(a,b){var s=null,r=a==null,q=r?"Invalid XZ archive":"Invalid XZ archive: "+a
if(!r&&B.b.J(a,"LZMA dictionary size "))return new A.eW(q,s,s)
r=B.hy.q(0,a)
return r?new A.dy(q,s,s):new A.cW(q,s,s)},
qD:function qD(a,b){this.a=a
this.b=b},
qF:function qF(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
qE:function qE(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
xP(a,b){return 0},
rk:function rk(a){var _=this
_.a=-1
_.r=_.f=_.e=_.c=0
_.w=""
_.x=a},
rl:function rl(a){this.a=a},
JL(a,b){var s=b*8,r=a<s?a:s
if(r<=0)return null
return r<524288e3?r:524288e3},
EV(a){var s,r,q,p,o,n
if(a==null)return!1
for(s=a.length,r=0;r+4<=s;){if(!(r>=0&&r<s))return A.a(a,r)
q=a[r]
p=r+1
if(!(p<s))return A.a(a,p)
p=a[p]
o=r+2
if(!(o<s))return A.a(a,o)
o=a[o]
n=r+3
if(!(n<s))return A.a(a,n)
n=a[n]
if((q|p<<8)>>>0===1)return!0
r+=4+((o|n<<8)>>>0)}return!1},
le(a){return a.length<B.c.K(J.xe(B.d.gA(a)),1)?new Uint8Array(A.ak(a)):a},
ri:function ri(a,b,c){this.a=a
this.c=b
this.d=c},
i6:function i6(a,b){this.a=a
this.b=b},
ld:function ld(a,b,c,d){var _=this
_.b=0
_.c=a
_.w=_.r=_.f=_.e=_.d=0
_.x=""
_.y=null
_.z=b
_.as=_.Q=!1
_.ax=_.at=null
_.ch=c
_.cx=_.CW=null
_.cy=d
_.db=!1},
ro:function ro(a,b,c){this.a=a
this.b=b
this.c=c},
rn:function rn(a){this.a=a},
i7:function i7(){var _=this
_.as=_.Q=_.y=_.x=_.w=_.r=_.f=_.e=_.c=_.a=0
_.at=""
_.ax=null
_.ay=""
_.CW=_.ch=null},
rm:function rm(a,b,c,d,e,f){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f},
Bc(a){var s,r,q,p,o,n,m=null
if(a==null)return m
s=A.aN(a,0,m)
for(r=a.length,q=0;p=q+4,p<=r;){o=s.getUint16(q,!0)
n=s.getUint16(q+2,!0)
if(o===21589&&n>=5&&q+9<=r){if(!(p>=0&&p<r))return A.a(a,p)
return(a[p]&1)!==0?s.getUint32(q+5,!0):m}q+=4+n}return m},
lc:function lc(){this.a=$},
rj:function rj(a,b,c,d,e,f,g){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f
_.r=g},
th:function th(){},
ti:function ti(a,b,c,d,e,f){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f},
xo(a,b){var s=new A.nC()
s.kA(a,b)
return s},
nC:function nC(){this.a=$
this.b=0
this.c=2147483647},
By(a){var s
if(a>=0&&a<8192)s=a<16?64:a*4
else s=null
return s},
rg:function rg(){},
BV(a){return B.by},
u3:function u3(a){this.a=a},
u4:function u4(a,b,c,d,e){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e},
jM:function jM(a,b,c){var _=this
_.a=a
_.b=null
_.c=b
_.d=null
_.e=c
_.f=!1
_.r=null
_.y=_.x=_.w=0},
lb:function lb(){},
rh:function rh(a,b,c,d,e){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e},
i8:function i8(a){var _=this
_.c=_.b=_.a=0
_.d=a
_.f=_.e=0
_.r=!1
_.w=32},
EY(a,b,c,d,e){var s,r,q,p,o,n,m,l,k
for(s=a.length,r=a.$flags|0,q=b,p=c,o=d;o>0;){n=e-p
n=n<o?n:o
for(m=0;m<n;++m){l=q+m
k=p+m
if(!(k>=0&&k<s))return A.a(a,k)
k=a[k]
r&2&&A.f(a)
if(!(l>=0&&l<s))return A.a(a,l)
a[l]=k}q+=n
p+=n
o-=n
if(p===e)p=0}return q},
A7(a,b,c,d){var s,r,q
a.$flags&2&&A.f(a,11)
s=d
r=c
q=b
do{a.setUint32(q,a.getUint32(r,!0),!0)
a.setUint32(q+4,a.getUint32(r+4,!0),!0)
q+=8
r+=8
s-=8}while(s>0)},
lk:function lk(a,b,c,d,e,f,g,h,i,j,k){var _=this
_.x=a
_.y=b
_.z=c
_.Q=d
_.ay=_.ax=_.at=_.as=0
_.ch=e
_.a=f
_.b=g
_.c=h
_.d=i
_.e=j
_.f=k
_.w=_.r=$},
i9(a){return new A.lf(a,null,null)},
FZ(){return A.l(A.i9("Block header is truncated"))},
Hd(){return A.l(A.i9("Raw block is truncated"))},
Hp(){return A.l(A.i9("RLE block byte is missing"))},
Gb(){return A.l(A.i9("Compressed block is truncated"))},
Ho(){return A.l(A.i9("Reserved block type"))},
G0(a){return A.l(A.i9("Block of "+a+" bytes exceeds the block limit"))},
lf:function lf(a,b,c){this.a=a
this.b=b
this.c=c},
rs:function rs(a,b){this.a=a
this.b=b
this.c=!1},
xQ:function xQ(a,b,c,d,e,f,g,h){var _=this
_.a=a
_.b=b
_.d=c
_.e=d
_.f=e
_.w=f
_.x=g
_.y=h},
bA(a){return new A.lg(a,null,null)},
H9(a){var s,r
for(s=1,r=0;r<a;++r)s*=2
return s},
Jn(a,b,c,a0){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d
if(b>=c)throw A.e(A.bA("Frame header is missing"))
s=a.length
if(!(b<s))return A.a(a,b)
r=a[b]
if((r&8)!==0)throw A.e(A.bA("Reserved bit is set in the frame header"))
q=b+1
p=(r&32)===0
o=!p
if(p){if(q>=c)throw A.e(A.bA("Window descriptor is missing"))
if(!(q<s))return A.a(a,q)
n=a[q];++q
m=A.H9(10+(n>>>3))
l=m+B.c.I(m,8)*(n&7)}else l=0
k=B.d3[r&3]
j=q+k
if(j>c)throw A.e(A.bA("Dictionary id is truncated"))
for(i=0,h=0;h<k;++h){p=q+h
if(!(p<s))return A.a(a,p)
i=(i|B.c.ai(a[p],h<<3>>>0))>>>0}g=r>>>6
if(g===0)f=o?1:0
else f=B.c.ai(1,g)
q=j+f
if(q>c)throw A.e(A.bA("Frame content size is truncated"))
if(f>0){for(h=f-1,e=0;h>=0;--h){if(e>35184372088832)throw A.e(A.bA("Frame content size is too large to decode"))
p=j+h
if(!(p<s))return A.a(a,p)
e=e*256+a[p]}if(f===2)e+=256
d=e}else{q=j
d=null}if(o){d.toString
l=d}if(l>a0)throw A.e(A.mJ("Window of "+l+" bytes is above the "+a0+" limit"))
return new A.rx(q-b,l,d,i,(r&4)!==0)},
EW(a,b){var s=b.c
if(s!=null&&a!==s)throw A.e(A.bA("Frame produced "+a+" bytes against the "+A.B(s)+" it declared"))},
xR(a,b,c,d,e){if(d===0)return
if(a.gl(a)<d)throw A.e(A.bA(e))
if(a.ea(b,c,d)<d)throw A.e(A.bA(e))},
lg:function lg(a,b,c){this.a=a
this.b=b
this.c=c},
rx:function rx(a,b,c,d,e){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e},
rw:function rw(a,b,c){this.a=a
this.b=b
this.c=c},
fv(a){return new A.lh(a,null,null)},
BJ(a0,a1,a2,a3,a4,a5){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a
if(a1>=a2)A.HJ()
for(s=a3.$flags|0,r=a4;r>=0;--r){s&2&&A.f(a3)
if(!(r<a3.length))return A.a(a3,r)
a3[r]=0}q=A.aN(a0,0,null)
if(!(a1<a0.length))return A.a(a0,a1)
p=(a0[a1]&15)+5
if(p>a5)A.FP(p,a5)
o=B.c.ai(1,p)
n=o+1
m=p+1
s=a4+1
l=o
k=4
j=0
i=!1
for(;;){if(!(n>1&&j<=a4))break
if(i){for(h=0,g=3;g===3;){g=A.yc(q,a1,a2,k,2)
k+=2
h+=g}j+=h
if(j>s)A.I1()
if(j>a4)break}f=(l<<1>>>0)-1-n
e=m-1
d=A.yc(q,a1,a2,k,e)
if(d<f){k+=e
c=d}else{c=A.yc(q,a1,a2,k,m)
if(c>=l)c-=f
k+=m}b=c-1
n-=b<0?-b:b
if(n<0)A.Hc()
a3.$flags&2&&A.f(a3)
if(!(j>=0&&j<a3.length))return A.a(a3,j)
a3[j]=b;++j
i=b===0
if(n<l){if(n<=1)break
m=B.c.gcZ(n)-1+1
l=B.c.al(1,m-1)}}if(n!==1)A.Hb()
a=B.c.K(k+7,3)
if(a1+a>a2)A.HK()
return new A.ry(a3,j-1,p,a)},
Ia(a,b,c,d,e,f){var s,r,q,p,o,n,m,l,k,j=B.c.ai(1,d)
a.b=d
s=a.a
r=$.yP()
A.BW(b,c,j,e,f)
for(q=f.$flags|0,p=s.$flags|0,o=0;o<j;++o){if(!(o<64))return A.a(e,o)
n=e[o]
if(!(n<256))return A.a(f,n)
m=f[n]
q&2&&A.f(f)
if(!(n<256))return A.a(f,n)
f[n]=m+1
if(!(m>=0&&m<2048))return A.a(r,m)
l=d-r[m]
k=B.c.al(m,l)
p&2&&A.f(s)
if(!(o<s.length))return A.a(s,o)
s[o]=(n|l<<8|k-j<<16)>>>0}},
yc(a,b,c,d,e){var s,r,q,p
if(e===0)return 0
s=b+B.c.K(d,3)
if(s+4<=c)r=a.getUint32(s,!0)
else for(r=0,q=0;q<4;++q){p=s+q
if(p<c)r|=B.c.ai(a.getUint8(p),q<<3>>>0)}return(r>>>(d&7)&B.c.al(1,e)-1)>>>0},
BW(a,b,c,d,e){var s,r,q,p,o,n,m,l,k,j=c-1
for(s=e.$flags|0,r=a.length,q=d.$flags|0,p=j,o=0;o<=b;++o){if(!(o<r))return A.a(a,o)
n=a[o]
if(n===-1){q&2&&A.f(d)
if(!(p>=0&&p<d.length))return A.a(d,p)
d[p]=o;--p
s&2&&A.f(e)
if(!(o<e.length))return A.a(e,o)
e[o]=1}else{s&2&&A.f(e)
if(!(o<e.length))return A.a(e,o)
e[o]=n}}m=(c>>>1)+(c>>>3)+3
for(l=0,o=0;o<=b;++o){if(!(o<r))return A.a(a,o)
n=a[o]
for(k=0;k<n;++k){q&2&&A.f(d)
if(!(l>=0&&l<d.length))return A.a(d,l)
d[l]=o
do l=(l+m&j)>>>0
while(l>p)}}if(l!==0)A.HM()},
HJ(){return A.l(A.fv("Table description is empty"))},
I1(){return A.l(A.fv("Zero run runs past the last symbol"))},
Hc(){return A.l(A.fv("Probabilities overshoot the table size"))},
Hb(){return A.l(A.fv("Probabilities do not add up to the table size"))},
HK(){return A.l(A.fv("Table description is truncated"))},
HM(){return A.l(A.fv("Table spread did not return to its start"))},
FP(a,b){return A.l(A.fv("Accuracy log "+a+" exceeds the "+b+" allowed here"))},
rz:function rz(a){this.a=a
this.b=0},
ry:function ry(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
lh:function lh(a,b,c){this.a=a
this.b=b
this.c=c},
bw(a){return new A.li(a,null,null)},
EX(){var s=new Uint8Array(256),r=new Int16Array(256),q=new Uint8Array(64),p=new Uint16Array(256),o=new Uint32Array(13),n=new Uint32Array(64)
return new A.rA(s,r,q,p,o,new A.rz(n),new A.i8(new DataView(new ArrayBuffer(0))))},
Jo(a,b,c,d,e){var s,r,q,p,o,n,m,l,k,j,i
if(b>=c)A.HR()
s=a.length
if(!(b<s))return A.a(a,b)
r=a[b]
q=e.a
if(r>=128){p=r-127
o=B.c.K(p+1,1)
n=b+1
if(n+o>c)A.Gj()
for(m=q.$flags|0,l=0;l<p;l+=2){k=n+(l>>>1)
if(!(k<s))return A.a(a,k)
j=a[k]
m&2&&A.f(q)
if(!(l<256))return A.a(q,l)
q[l]=j>>>4
k=l+1
if(k<p){if(!(k<256))return A.a(q,k)
q[k]=j&15}}i=1+o}else{s=b+1
if(s+r>c)A.Gc()
p=A.Hf(a,s,r,q,e)
i=1+r}A.G2(d,q,p,e.e)
return i},
Hf(a,b,c,d,e){var s,r,q,p,o,n,m,l,k,j=A.BJ(a,b,b+c,e.b,255,6),i=e.f
A.Ia(i,j.a,j.b,j.c,e.c,e.d)
s=e.r
r=j.d
if(!s.ek(a,b+r,c-r))A.HV()
q=i.a
p=i.b
o=s.au(p)
n=s.au(p)
if(s.r||s.b>s.w)A.HW()
for(i=q.length,m=0;;){if(m+2>=256)A.Ba()
if(!(o>=0&&o<i))return A.a(q,o)
l=q[o]
k=m+1
d.$flags&2&&A.f(d)
if(!(m<256))return A.a(d,m)
d[m]=l&255
o=(l>>>16)+s.au(l>>>8&255)
s.fz()
if(s.r||s.b>s.w){if(!(n>=0&&n<i))return A.a(q,n)
l=q[n]
m=k+1
d.$flags&2&&A.f(d)
if(!(k<256))return A.a(d,k)
d[k]=l&255
break}if(k+2>=256)A.Ba()
if(!(n>=0&&n<i))return A.a(q,n)
l=q[n]
m=k+1
d.$flags&2&&A.f(d)
if(!(k<256))return A.a(d,k)
d[k]=l&255
n=(l>>>16)+s.au(l>>>8&255)
s.fz()
if(s.r||s.b>s.w){if(!(o<i))return A.a(q,o)
l=q[o]
k=m+1
d.$flags&2&&A.f(d)
if(!(m<256))return A.a(d,m)
d[m]=l&255
m=k
break}}return m},
G2(a,a0,a1,a2){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b
if(a1<1||a1>=256)A.HX(a1)
for(s=0,r=0;r<a1;++r){if(!(r<256))return A.a(a0,r)
q=a0[r]
if(q>11)A.HZ(q)
if(q>0)s+=B.c.al(1,q-1)}if(s===0)A.Gm()
p=B.c.gcZ(s)-1+1
if(p>11)A.HL(p)
o=B.c.al(1,p)
n=o-s
if(n<=0||(n&n-1)>>>0!==0)A.I_()
m=B.c.gcZ(n)
a0.$flags&2&&A.f(a0)
if(!(a1>=0&&a1<256))return A.a(a0,a1)
a0[a1]=m-1+1
l=a.c=a1+1
for(m=a2.$flags|0,q=12;q>=0;--q){m&2&&A.f(a2)
if(!(q<13))return A.a(a2,q)
a2[q]=0}for(k=0;k<l;++k){if(!(k<256))return A.a(a0,k)
q=a0[k]
if(q>0){if(!(q<13))return A.a(a2,q)
j=a2[q]
i=B.c.al(1,q-1)
m&2&&A.f(a2)
if(!(q<13))return A.a(a2,q)
a2[q]=j+i}}h=a2[1]
if(h<2||(h&1)!==0)A.HY(h)
for(m=a2.$flags|0,g=0,q=1;q<=p;++q){if(!(q<13))return A.a(a2,q)
f=a2[q]
m&2&&A.f(a2)
if(!(q<13))return A.a(a2,q)
a2[q]=g
g+=f}if(g!==o)A.I0()
e=a.a
a.b=p
for(m=a2.$flags|0,j=e.$flags|0,i=p+1,k=0;k<l;++k){if(!(k<256))return A.a(a0,k)
q=a0[k]
if(q===0)continue
d=(k|i-q<<8)>>>0
f=B.c.al(1,q-1)
if(!(q<13))return A.a(a2,q)
c=a2[q]
for(r=0;r<f;++r){b=c+r
j&2&&A.f(e)
if(!(b<2048))return A.a(e,b)
e[b]=d}m&2&&A.f(a2)
if(!(q<13))return A.a(a2,q)
a2[q]=c+f}},
Bn(a,b,c,d,e,f,g){var s,r,q,p,o,n,m
if(g===0){s=new A.i8(new DataView(new ArrayBuffer(0)))
if(!s.ek(b,c,d)||!s.gjf())A.Gl()
return}s=new A.i8(new DataView(new ArrayBuffer(0)))
if(!s.ek(b,c,d))A.HC()
r=a.a
for(q=32-a.b,p=0;p<g;++p){if(s.r||s.b>s.w)A.HD()
o=s.a
n=s.b
o=B.c.dt(B.c.al(o,n),q)
if(!(o<2048))return A.a(r,o)
m=r[o]
o=f+p
e.$flags&2&&A.f(e)
if(!(o>=0&&o<e.length))return A.a(e,o)
e[o]=m&255
s.b=n+(m>>>8)
s.fz()}if(!s.gjf())A.HE()},
HR(){return A.l(A.bw("Tree description is empty"))},
Gj(){return A.l(A.bw("Direct weights are truncated"))},
Gc(){return A.l(A.bw("Compressed weights are truncated"))},
HV(){return A.l(A.bw("Weight bitstream is empty or unterminated"))},
HW(){return A.l(A.bw("Weight bitstream lacks its two initial states"))},
Ba(){return A.l(A.bw("Too many weights"))},
Gm(){return A.l(A.bw("Every weight is zero"))},
I_(){return A.l(A.bw("Weights do not complete a Huffman tree"))},
I0(){return A.l(A.bw("Weights do not fill the table exactly"))},
HC(){return A.l(A.bw("Stream is empty or unterminated"))},
Gl(){return A.l(A.bw("Stream owes no symbol but carries bits"))},
HD(){return A.l(A.bw("Stream is shorter than its literals"))},
HE(){return A.l(A.bw("Stream length does not match its literals"))},
HX(a){return A.l(A.bw("Weight count "+a+" is out of range"))},
HZ(a){return A.l(A.bw("Weight "+a+" exceeds the longest code allowed"))},
HY(a){return A.l(A.bw("A complete tree needs an even count of two or more longest codes, not "+a))},
HL(a){return A.l(A.bw("Table log "+a+" is too large"))},
rB:function rB(a){this.a=a
this.c=this.b=0},
li:function li(a,b,c){this.a=a
this.b=b
this.c=c},
rA:function rA(a,b,c,d,e,f,g){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f
_.r=g},
cC(a){return new A.lj(a,null,null)},
GY(){return A.l(A.cC("Literals section is empty"))},
yb(){return A.l(A.cC("Literals header is truncated"))},
AR(){return A.l(A.cC("Literals are larger than a block"))},
Hq(){return A.l(A.cC("RLE literal byte is missing"))},
He(){return A.l(A.cC("Raw literals are truncated"))},
Ga(){return A.l(A.cC("Coded literals are truncated"))},
HS(){return A.l(A.cC("Treeless literals without an earlier tree"))},
GX(){return A.l(A.cC("Literal streams are missing"))},
Gp(){return A.l(A.cC("Four streams need at least ten bytes"))},
Gq(){return A.l(A.cC("Four streams need at least six literals"))},
GU(){return A.l(A.cC("Jump table declares an empty stream"))},
GV(){return A.l(A.cC("Jump table overruns the streams"))},
lj:function lj(a,b,c){this.a=a
this.b=b
this.c=c},
rC:function rC(a,b,c,d,e){var _=this
_.a=a
_.c=_.b=0
_.d=b
_.e=c
_.f=d
_.r=e
_.w=!1},
bx(a){return new A.ll(a,null,null)},
Hx(){return A.l(A.bx("Sequences section is empty"))},
B2(){return A.l(A.bx("Sequence count is truncated"))},
Gn(){return A.l(A.bx("Extraneous data present in the sequences section"))},
Gd(){return A.l(A.bx("Compression modes byte is missing"))},
Hn(){return A.l(A.bx("Reserved bits in the compression modes"))},
Hw(){return A.l(A.bx("Sequence bitstream is missing"))},
G_(){return A.l(A.bx("Block output is larger than a block"))},
Hs(){return A.l(A.bx("RLE table symbol is missing"))},
Hm(){return A.l(A.bx("Repeat mode with no table to repeat"))},
H6(a){return A.l(A.bx("Sequences reach outside the block: "+a.p(0)))},
Hr(a){return A.l(A.bx("RLE table symbol "+a+" is too large"))},
ll:function ll(a,b,c){this.a=a
this.b=b
this.c=c},
rD:function rD(){},
rE:function rE(a,b,c){var _=this
_.a=a
_.b=b
_.c=c
_.y=_.x=_.w=_.r=_.f=_.e=_.d=0
_.z=!1},
A6(a,b){var s,r,q,p,o=a.length
if(!(b<o))return A.a(a,b)
s=a[b]
r=b+1
if(!(r<o))return A.a(a,r)
r=a[r]
q=b+2
if(!(q<o))return A.a(a,q)
q=a[q]
p=b+3
if(!(p<o))return A.a(a,p)
return(s|r<<8|q<<16|a[p]<<24)>>>0},
rt:function rt(a,b){this.a=a
this.b=b},
rv:function rv(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
ru:function ru(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
mw(a,b,c){var s,r,q,p="The decoded data is larger than the "
if(b==null)return c.$1(a)
s=new A.hr(a,b,a.a)
r=null
try{r=c.$1(s)}catch(q){if(s.e)throw A.e(A.mJ(p+A.B(b)+" bytes allowed"))
throw q}if(s.e)throw A.e(A.mJ(p+A.B(b)+" bytes allowed"))
return r},
hr:function hr(a,b,c){var _=this
_.b=a
_.c=b
_.d=0
_.e=!1
_.a=c},
eJ:function eJ(a,b){this.a=a
this.b=b},
re:function re(a,b,c,d,e,f,g,h){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f
_.r=g
_.x=_.w=0
_.y=h
_.z=$},
AH(a,b){var s,r
try{s=a.a3(b)
return s}catch(r){if(t.d.b(A.au(r)))return null
else throw r}},
JM(a,b,c){var s=A.AH(B.j,a)
s=s
if(s==null){s=A.aA(a)
s=A.bv(new A.ai(a,s.h("b(z.E)").a(new A.x2()),s.h("ai<z.E,b>")),0,null)}return s},
JN(a,b){var s
if(b.gl(b)<5||b.P()!==1||b.V()!==A.eN(a,0))return null
s=A.AH(B.j,b.X())
return s==null||s.length===0?null:s},
x2:function x2(){},
zV(a,b){var s,r,q,p=a.length,o=b.length
if(p!==o)return!1
for(s=0,r=0;r<p;++r){q=a[r]
if(!(r<o))return A.a(b,r)
s|=q^b[r]}return s===0},
Dl(a,b,c){var s,r,q,p=new A.mF(a),o=new Uint8Array(16)
o[0]=1
s=new Uint8Array(16)
r=new Uint8Array(32)
q=A.Dm(a)
B.d.a6(s,0,o)
p.d=new A.mG(q,(a.length/4|0)+6,!0,s,r)
p.e=A.zf(b)
return p},
mF:function mF(a){var _=this
_.a=a
_.f=_.e=_.d=$},
Dm(a){var s,r,q,p,o,n,m,l,k,j,i=a.length,h=i/4|0
if(i!==16&&i!==24&&i!==32)throw A.e(A.dz(i,"key","Must be 16, 24 or 32 bytes"))
s=4*(h+7)
r=new Uint32Array(s)
for(q=0;q<h;++q){p=4*q
if(!(p<i))return A.a(a,p)
o=a[p]
n=p+1
if(!(n<i))return A.a(a,n)
n=a[n]
m=p+2
if(!(m<i))return A.a(a,m)
m=a[m]
p+=3
if(!(p<i))return A.a(a,p)
p=a[p]
if(!(q<s))return A.a(r,q)
r[q]=(o<<24|n<<16|m<<8|p)>>>0}for(i=h===8,q=h,l=1;q<s;++q){p=q-1
if(!(p>=0))return A.a(r,p)
k=r[p]
p=B.c.B(q,h)
if(p===0){p=B.r[k>>>16&255]
o=B.r[k>>>8&255]
n=B.r[k&255]
m=k>>>24
if(!(m<256))return A.a(B.r,m)
k=(p<<24|o<<16|n<<8|B.r[m])^l<<24
j=l<<1
l=(l&128)!==0?j^283:j}else if(i&&p===4){p=k>>>24
if(!(p<256))return A.a(B.r,p)
k=B.r[p]<<24|B.r[k>>>16&255]<<16|B.r[k>>>8&255]<<8|B.r[k&255]}p=q-h
if(!(p>=0))return A.a(r,p)
r[q]=(r[p]^k)>>>0}return r},
mG:function mG(a,b,c,d,e){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=32},
aB(a){return new A.cW(a,null,null)},
Dn(a){return new A.dy(a,null,null)},
mJ(a){return new A.eW(a,null,null)},
Do(a){return new A.eX(a,null,null)},
cW:function cW(a,b,c){this.a=a
this.b=b
this.c=c},
dy:function dy(a,b,c){this.a=a
this.b=b
this.c=c},
h1:function h1(a,b,c){this.a=a
this.b=b
this.c=c},
eW:function eW(a,b,c){this.a=a
this.b=b
this.c=c},
h2:function h2(a,b,c){this.a=a
this.b=b
this.c=c},
eX:function eX(a,b,c){this.a=a
this.b=b
this.c=c},
h6:function h6(a,b){this.a=a
this.b=b},
pf:function pf(a,b,c){var _=this
_.b=a
_.c=0
_.e=b
_.f=0
_.r=null
_.a=c},
fT(a,b,c,d){var s,r,q,p=c,o=new A.t0($.y5)
$.y5=o
try{if(d.$0())return!0
if(p){r=A.aB("Invalid "+a+" data")
throw A.e(r)}return!1}catch(q){s=A.au(q)
A.Bz(s)
if(s instanceof A.n0)A.xn(s.a,s.b)
if(!A.ys(s))throw q
if(s instanceof A.eX||s instanceof A.h1||s instanceof A.h2||s instanceof A.eW)throw q
if(s instanceof A.dy){if(c){r=A.aB(s.a)
throw A.e(r)}return!1}if(s instanceof A.cW){if(p)throw q
return!1}if(p){r=A.aB("Invalid "+a+" data: "+A.B(s))
throw A.e(r)}return!1}finally{$.y5=o.a}},
Bz(a){return!1},
ys(a){return a instanceof A.cW||a instanceof A.dy||t.d.b(a)||t.qq.b(a)||t.bs.b(a)},
t0:function t0(a){this.a=a},
n0:function n0(){},
hf:function hf(){},
jG:function jG(a){this.a=a},
nF:function nF(){},
bq(a,b,c,d){var s,r,q,p,o=new A.bD(b)
if(d==null)d=0
A.aU(d,"offset")
if(d<0)d=0
else{s=a.length
if(d>s)d=s}r=a.length-d
if(c==null)c=r
if(c<0||c>r)c=r
q=t.p.b(a)?a:new Uint8Array(A.ak(a))
p=J.cU(B.d.gA(q),q.byteOffset+d,c)
o.b=p
o.d=p.length
return o},
bD:function bD(a){var _=this
_.b=null
_.c=0
_.d=$
_.a=a},
jN:function jN(){},
nG:function nG(a){this.a=a},
eo(a){var s=a==null?32768:a
return new A.db(new Uint8Array(s),B.f)},
db:function db(a,b){this.b=0
this.c=a
this.a=b},
cM:function cM(){},
zf(a){var s,r=new Uint32Array(5),q=new Uint32Array(80)
r=new A.pd(r,q,new Uint8Array(64))
r.b_()
q=new Uint32Array(5)
s=new Uint32Array(5)
r=new A.nB(r,q,s,new Uint8Array(20))
r.kz(a)
return r},
Jl(a5,a6,a7,a8){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4
if(a7<1)throw A.e(A.dz(a7,"iterations","Must be positive"))
s=A.zf(a5)
r=s.a
q=r.b
p=r.a
o=s.b
n=[o,s.c]
m=new Uint8Array(a8)
l=new Uint8Array(4)
k=new Uint8Array(20)
j=new Uint32Array(5)
i=new Uint32Array(5)
for(h=a6.length,g=q.$flags|0,f=1,e=0;e<a8;++f,e+=20){l[0]=f>>>24
l[1]=f>>>16&255
l[2]=f>>>8&255
l[3]=f&255
r.bV(a6,0,h)
r.bV(l,0,4)
s.cA(k,0)
for(d=0;d<5;++d){c=4*d
if(!(c<20))return A.a(k,c)
b=k[c]
a=c+1
if(!(a<20))return A.a(k,a)
a=k[a]
a0=c+2
if(!(a0<20))return A.a(k,a0)
a0=k[a0]
a1=c+3
if(!(a1<20))return A.a(k,a1)
j[d]=(b<<24|a<<16|a0<<8|k[a1])>>>0
i[d]=j[d]}for(a2=1;a2<a7;++a2){for(b=n.length,a3=0;a3<b;++a3){a4=n[a3]
B.n.a6(q,0,j)
g&2&&A.f(q)
q[5]=2147483648
B.n.R(q,6,15,0)
q[15]=672
B.n.a6(p,0,a4)
r.ho()
B.n.a6(j,0,p)}for(d=0;d<5;++d)i[d]=(i[d]^j[d])>>>0}B.n.a6(p,0,o)
d=r.d=0
r.e=64
for(;;){if(!(d<20&&e+d<a8))break
b=e+d
a=d>>>2
if(!(a<5))return A.a(i,a)
a=B.c.dt(i[a],24-8*(d&3))
if(!(b<a8))return A.a(m,b)
m[b]=a&255;++d}}return m},
pd:function pd(a,b,c){var _=this
_.a=a
_.b=b
_.c=c
_.e=_.d=0},
nB:function nB(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
jz:function jz(a){this.$ti=a},
k6:function k6(a){this.$ti=a},
fx:function fx(){},
h9:function h9(){},
v4(a,b,c){return A.I9(a,b,c)},
I9(a,b,c){var s=0,r=A.a5(t.n6),q,p=2,o=[],n=[],m,l
var $async$v4=A.a0(function(d,e){if(d===1){o.push(e)
s=p}for(;;)switch(s){case 0:c=c
if(c==null){A.yy()
l=A.d([],t.sL)
c=new A.eZ(l)}p=3
m=B.a.e3($.yO(),new A.v5(a))
s=6
return A.C(A.mx(m,c,b),$async$v4)
case 6:l=e
q=l
n=[1]
s=4
break
n.push(5)
s=4
break
case 3:n=[2]
case 4:p=2
c.aO()
s=n.pop()
break
case 5:case 1:return A.a3(q,r)
case 2:return A.a2(o.at(-1),r)}})
return A.a4($async$v4,r)},
I2(a){var s,r,q,p,o,n,m,l,k=u.h
switch(a.a.a){case 0:s=a.b
r=A.cw(a.c)
q=r.a
p=q.e
o=A.J(s)
n=t.N
m=t.gG
m=new A.k2(p,A.w(n,m),A.w(n,m),A.w(n,n),A.w(n,t.yO))
m.kB(p,new A.ai(s,o.h("bu(1)").a(A.Jk()),o.h("ai<1,bu>")))
l=m.ao(r)
m=q.Q
s=A.T(m,n)
if(!B.a.q(m,k))s.push(k)
s=A.oL(r,q.fT(s))
s.cC("lemma",l)
s=s.cw()
break
case 1:s=A.JJ(a.c,B.a.gaw(a.b))
break
default:s=null}return s},
v5:function v5(a){this.a=a},
h0:function h0(a,b){this.a=a
this.b=b},
DP(a){return new A.fb(t.gC.a(a),A.w(t.N,t.K))},
xs(a){var s={}
s.a=0
return new A.nO(s,a)},
jR(a,b){var s=0,r=A.a5(t.H),q,p,o,n
var $async$jR=A.a0(function(c,d){if(c===1)return A.a2(d,r)
for(;;)switch(s){case 0:n=new A.kz()
$.x5()
n.fZ()
q=a.gu(a),p=t.H
case 2:if(!q.k()){s=3
break}o=q.gn()
if(n.giY()<40){s=2
break}b.$1(o)
s=4
return A.C(A.zb(B.a4,p),$async$jR)
case 4:o=n.b
n.a=o==null?$.kn.$0():o
s=2
break
case 3:return A.a3(null,r)}})
return A.a4($async$jR,r)},
DQ(a,b){var s
if(B.a.aN($.yO(),new A.nN(a))){A.yy()
s=A.d([],t.sL)
s=new A.lC(new A.eZ(s))}else s=null
return A.v4(a,b,s)},
fb:function fb(a,b){this.a=a
this.b=b},
nV:function nV(a){this.a=a},
nU:function nU(a){this.a=a},
nP:function nP(a){this.a=a},
nW:function nW(a){this.a=a},
nQ:function nQ(a){this.a=a},
nR:function nR(a){this.a=a},
nS:function nS(){},
nT:function nT(a){this.a=a},
nO:function nO(a,b){this.a=a
this.b=b},
nN:function nN(a){this.a=a},
nM:function nM(a){this.a=a},
lC:function lC(a){this.a=a},
lB:function lB(a){this.a=a},
wJ(){var s=0,r=A.a5(t.gC),q,p,o,n,m
var $async$wJ=A.a0(function(a,b){if(a===1)return A.a2(b,r)
for(;;)switch(s){case 0:o=v.G
n=A.aa(A.aa(o.indexedDB).open("crispfolio",1))
n.onupgradeneeded=A.j4(new A.wK(n))
m=A
s=3
return A.C(A.yd(n),$async$wJ)
case 3:p=m.aa(b)
if(!("window" in o)){q=new A.ih(p)
s=1
break}A.wP(A.aa(A.aa(A.aa(A.aa(o.window).navigator).storage).persist()),t.v).df(new A.wL(),new A.wM(),t.H)
q=new A.ih(p)
s=1
break
case 1:return A.a3(q,r)}})
return A.a4($async$wJ,r)},
yd(a){var s=new A.U($.V,t.nR),r=new A.cd(s,t.le)
a.onsuccess=A.j4(new A.uP(r,a))
a.onerror=A.j4(new A.uQ(r,a))
return s},
my(a){return a.byteLength===J.xe(B.d.gA(a))?a:new Uint8Array(A.ak(a))},
wK:function wK(a){this.a=a},
wL:function wL(){},
wM:function wM(){},
uP:function uP(a,b){this.a=a
this.b=b},
uQ:function uQ(a,b){this.a=a
this.b=b},
ih:function ih(a){this.a=a},
rZ:function rZ(a){this.a=a},
t_:function t_(a,b){this.a=a
this.b=b},
rY:function rY(a,b){this.a=a
this.b=b},
rX:function rX(a){this.a=a},
yu(){return A.Jd()},
Jd(){var s=0,r=A.a5(t.H),q,p,o,n
var $async$yu=A.a0(function(a,b){if(a===1)return A.a2(b,r)
for(;;)switch(s){case 0:q={}
p=v.G
o=A.wJ().fF(A.J7(),t.z6)
n=A.aR(t.S)
q.a=A.zc(null,t.H)
p.onmessage=A.j4(new A.wA(q,n,new A.wB(p,n,o)))
p.postMessage(A.d(["ready"],t.s))
return A.a3(null,r)}})
return A.a4($async$yu,r)},
wB:function wB(a,b,c){this.a=a
this.b=b
this.c=c},
wD:function wD(a,b){this.a=a
this.b=b},
wC:function wC(a,b,c){this.a=a
this.b=b
this.c=c},
wA:function wA(a,b,c){this.a=a
this.b=b
this.c=c},
wz:function wz(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
lI:function lI(){},
Gy(a){var s,r,q,p,o="0123456789abcdef",n=a.length,m=n*2,l=new Uint8Array(m)
for(s=0,r=0;s<n;++s){q=a[s]
p=r+1
if(!(r<m))return A.a(l,r)
l[r]=o.charCodeAt(q>>>4&15)
r=p+1
if(!(p<m))return A.a(l,p)
l[p]=o.charCodeAt(q&15)}return A.bv(l,0,null)},
d0:function d0(a){this.a=a},
jA:function jA(){this.a=null},
jJ:function jJ(){},
jK:function jK(){},
lF:function lF(){},
lH:function lH(){},
lG:function lG(a,b,c,d,e,f,g,h){var _=this
_.y=a
_.z=b
_.a=c
_.b=d
_.c=e
_.d=f
_.e=0
_.f=g
_.r=0
_.w=!1
_.x=h},
n5:function n5(a){this.a=a},
jB:function jB(a,b,c){this.a=a
this.b=b
this.c=c},
nb:function nb(a){this.a=a},
nc:function nc(a){this.a=a},
IH(a){var s
A:{if("ORTH"===a||65===a){s=B.c4
break A}if("LOWER"===a||66===a){s=B.c5
break A}if("NORM"===a||67===a){s=B.c6
break A}if("SHAPE"===a||68===a){s=B.c9
break A}if("PREFIX"===a||69===a){s=B.c7
break A}if("SUFFIX"===a||70===a){s=B.c8
break A}if("SPACY"===a||81===a){s=B.ca
break A}if("IS_SPACE"===a||6===a){s=B.cb
break A}s=A.l(A.O("The pipeline looks at "+A.B(a)+", which is not supported",null,null))}return s},
cq:function cq(a,b){this.a=a
this.b=b},
dg:function dg(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
o6:function o6(a,b){this.a=a
this.b=b},
o7:function o7(a,b,c){this.a=a
this.b=b
this.c=c},
c4(a,b,c,d){var s=b*(d>>>16),r=b*(d&65535)+(s&65535)*65536
$.bn=B.c.I(r,4294967296)+B.c.I(s,65536)+A.AS(b,c)+A.AS(a,d)>>>0
return r>>>0},
AS(a,b){return(a&65535)*b+((a>>>16)*b&65535)*65536>>>0},
dt(a,b){var s,r,q,p,o=a.length
if(!(b<o))return A.a(a,b)
s=a[b]
r=b+1
if(!(r<o))return A.a(a,r)
r=a[r]
q=b+2
if(!(q<o))return A.a(a,q)
q=a[q]
p=b+3
if(!(p<o))return A.a(a,p)
return s+(r<<8>>>0)+(q<<16>>>0)+a[p]*16777216},
wH(a,b,c){var s,r,q,p,o,n,m,l,k,j,i,h=3332679571,g=1540483477,f=(c==null?a.length:c)-b,e=A.c4(0,f,h,g)^1,d=$.bn
for(s=b+((f&4294967288)>>>0),r=b;r<s;r+=8){q=A.c4(A.dt(a,r+4),A.dt(a,r),h,g)
p=$.bn
q=A.c4(p,(q^p>>>15)>>>0,h,g)
e=A.c4((d^$.bn)>>>0,(e^q)>>>0,h,g)
d=$.bn}o=f&7
if(o>0){for(n=o-1,m=a.length,l=n,k=0;l>=4;--l){j=r+l
if(!(j<m))return A.a(a,j)
k=k<<8|a[j]}if(o>4)n=3
i=0
for(;n>=0;--n){j=r+n
if(!(j<m))return A.a(a,j)
i=i*256+a[j]}e=A.c4((d^k)>>>0,(e^i)>>>0,h,g)
d=$.bn}e=A.c4(d,(e^d>>>15)>>>0,h,g)
d=$.bn
return new A.b9(d,(e^d>>>15)>>>0)},
eP(a){var s
if(a.length===0)return B.aC
s=B.b6.i(0,a)
return s!=null?new A.b9(0,s):A.wH(B.l.M(a),0,null)},
uH(a,b){var s
b=A.c4(a,(b^a>>>1)>>>0,4283543511,3981806797)
s=$.bn
return(A.c4(s,(b^s>>>1)>>>0,3301882366,444984403)^$.bn>>>1)>>>0},
Jg(a,a0){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c=4294967296,b={}
b.a=0
b.b=a0
b.c=0
b.d=a0
s=a.length
r=(s&4294967280)>>>0
b.e=b.f=0
q=new A.wF(b)
p=new A.wG(b)
for(o=0;o<r;o+=16){b.e=A.dt(a,o)
b.f=A.dt(a,o+4)
q.$0()
n=b.a
m=b.b
l=((m<<27|n>>>5)>>>0)+b.d
k=b.c
j=l>4294967295?1:0
l=(l>>>0)*5+1390208809
b.a=(((n<<27|m>>>5)>>>0)+k+j>>>0)*5+B.c.I(l,c)>>>0
b.b=l>>>0
b.e=A.dt(a,o+8)
b.f=A.dt(a,o+12)
p.$0()
j=b.c
k=b.d
l=((k<<31|j>>>1)>>>0)+b.b
m=b.a
n=l>4294967295?1:0
l=(l>>>0)*5+944331445
b.c=(((j<<31|k>>>1)>>>0)+m+n>>>0)*5+B.c.I(l,c)>>>0
b.d=l>>>0}i=s-r
if(i>0){h=new Uint8Array(16)
B.d.N(h,0,i,a,r)
if(i>8){b.e=A.dt(h,8)
b.f=A.dt(h,12)
p.$0()}b.e=A.dt(h,0)
b.f=A.dt(h,4)
q.$0()}g=(b.b^s)>>>0
b.b=g
f=b.d=(b.d^s)>>>0
g=b.b=g+f
n=b.a
m=b.c
k=g>4294967295?1:0
e=b.a=n+m+k>>>0
g=b.b=g>>>0
f=b.d=f+g
n=f>4294967295?1:0
b.c=m+e+n>>>0
b.d=f>>>0
b.b=A.uH(e,g)
b.a=$.bn
f=b.d=A.uH(b.c,b.d)
d=b.c=$.bn
n=b.b+=f
m=b.a
k=n>4294967295?1:0
e=b.a=m+d+k>>>0
g=b.b=n>>>0
f=b.d=f+g
n=f>4294967295?1:0
d=d+e+n>>>0
b.c=d
f=f>>>0
b.d=f
return A.d([g,e,f,d],t.t)},
b9:function b9(a,b){this.a=a
this.b=b},
wF:function wF(a){this.a=a},
wG:function wG(a){this.a=a},
Ay(a,b){var s,r;++b
s=a.length
for(;;){if(!(b<s))return A.a(a,b)
r=a[b]
if(!(r!==34))break
b+=r===92?2:1}return b+1},
dr(a,b){var s=a.length
for(;;){if(!(b<s))return A.a(a,b)
if(!(a[b]<=32))break;++b}return b},
Az(a,b){var s,r,q
for(s=a.length,r=0;;){if(!(b>=0&&b<s))return A.a(a,b)
q=a[b]
if(q===34)b=A.Ay(a,b)
else if(q===123||q===91){++r;++b}else if(q===125||q===93||q===44){if(r===0)return b;++b
if(q===44)continue;--r}else{++b
continue}if(r===0)return b}},
xu(a,b){return new A.M(A.DR(a,b),t.Y)},
DR(a,b){return function(){var s=a,r=b
var q=0,p=2,o=[],n,m,l,k,j,i,h,g,f,e,d,c,a0,a1
return function $async$xu(a2,a3,a4){if(a3===1){o.push(a4)
q=p}for(;;)A:switch(q){case 0:e=A.B4(s,123)
d=new A.lL(s,new Uint8Array(256))
c=new Uint32Array(4096)
a0=s.length
a1=0
case 3:if(!(e>=0&&e<a0)){A.a(s,e)
q=1
break}if(!(s[e]!==125)){q=4
break}n=a1*2
if(n===c.length){m=new Uint32Array(a1*4)
B.n.a7(m,0,n,c)
c=m}c.$flags&2&&A.f(c)
l=c.length
if(!(n<l)){A.a(c,n)
q=1
break}c[n]=e
k=A.dr(s,d.au(e));++n
j=A.wH(d.b,0,d.c)
c.$flags&2&&A.f(c)
if(!(n<l)){A.a(c,n)
q=1
break}c[n]=j.b
e=A.dr(s,A.Az(s,A.dr(s,k+1)))
if(!(e<a0)){A.a(s,e)
q=1
break}if(s[e]===44)e=A.dr(s,e+1);++a1
q=a1%5000===0?5:6
break
case 5:q=7
return a2.b=null,1
case 7:case 6:q=3
break
case 4:for(a0=a1*2,i=16;i<a0;)i*=2
h=new Uint32Array(i)
a0=c.length,n=i-1,g=0
case 8:if(!(g<a1)){q=10
break}l=g*2
k=l+1
if(!(k<a0)){A.a(c,k)
q=1
break}f=(c[k]&n)>>>0
for(;;){if(!(f>=0&&f<i)){A.a(h,f)
q=1
break A}if(!(h[f]!==0))break
f=(f+1&n)>>>0}if(!(l<a0)){A.a(c,l)
q=1
break}l=c[l]
if(!(f<i)){A.a(h,f)
q=1
break}h[f]=l
q=B.c.B(g,5e4)===49999?11:12
break
case 11:q=13
return a2.b=null,1
case 13:case 12:case 9:++g
q=8
break
case 10:r.$1(new A.ho(s,h,a1))
case 1:return 0
case 2:return a2.c=o.at(-1),3}}}},
B4(a,b){var s=A.dr(a,0)
if(!(s<a.length))return A.a(a,s)
if(a[s]!==b)throw A.e(B.cv)
return A.dr(a,s+1)},
Bs(a,b){return new A.M(A.IJ(a,b),t.Y)},
IJ(a,b){return function(){var s=a,r=b
var q=0,p=2,o=[],n,m,l,k,j,i,h
return function $async$Bs(c,d,e){if(d===1){o.push(e)
q=p}for(;;)switch(q){case 0:l=new A.lL(s,new Uint8Array(256))
k=A.B4(s,91)
j=s.length
i=t.L
h=0
case 3:if(!(k>=0&&k<j)){A.a(s,k)
q=1
break}if(!(s[k]!==93)){q=4
break}k=A.dr(s,l.au(k))
n=A.wH(l.b,0,l.c)
if(r.S(n)){m=i.a(A.aj(l.b,0,l.c))
r.m(0,n,new A.dX(!1).co(m,0,null,!0))}if(!(k<j)){A.a(s,k)
q=1
break}if(s[k]===44)k=A.dr(s,k+1)
q=B.c.B(h,5000)===4999?5:6
break
case 5:q=7
return c.b=null,1
case 7:case 6:++h
q=3
break
case 4:case 1:return 0
case 2:return c.c=o.at(-1),3}}}},
lL:function lL(a,b){this.a=a
this.b=b
this.c=0},
ho:function ho(a,b,c){this.a=a
this.b=b
this.c=c},
Jm(a){var s,r,q,p,o,n,m=new A.as("")
for(s=A.e2(a),r=s.length,q=0;q<s.length;s.length===r||(0,A.o)(s),++q){p=s[q]
switch(p){case 198:m.a+="Ae"
break
case 230:m.a+="ae"
break
case 338:m.a+="Oe"
break
case 339:m.a+="oe"
break
case 118:m.a+="u"
break
case 86:m.a+="U"
break
case 106:m.a+="i"
break
case 74:m.a+="I"
break
default:o=A.a7(p)
if(p>=768){n=$.CG()
n=!n.b.test(o)}else n=!0
if(n)m.a+=o}}s=m.a
return s.charCodeAt(0)==0?s:s},
IB(a){var s=A.cS(a)
if(s.length<=3||!B.b.aD(s,"que")||B.hs.q(0,s))return-1
return a.length-3},
kv:function kv(){},
k1:function k1(a){this.a=a},
k0:function k0(){},
xh(a,b,c,d,e){var s=new A.mH(c,d,e,(e+3&4294967292)>>>0,(d+7&4294967288)>>>0)
s.kq(a,b,c,d,e)
return s},
eV(a,b){var s=b.aE("W"),r=b.aE("b").b,q=s.a
return A.xh(a,s.b,r,r.length,q.gD(q))},
EI(a,b,c){var s=new A.ew(c,A.d([],t.Ca))
s.kR(a,b,c)
return s},
oy:function oy(a,b){this.a=a
this.b=b},
en:function en(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
c9:function c9(a){this.a=a},
oC:function oC(a){this.a=a},
mH:function mH(a,b,c,d,e){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=$},
hx:function hx(a,b,c,d,e){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e},
lu:function lu(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
ew:function ew(a,b){var _=this
_.a=a
_.b=b
_.c=null
_.r=_.f=_.e=_.d=$},
qe:function qe(a){this.a=a},
J9(a){var s=a.a
return s<2097152?s*4294967296+a.b:a},
zw(a){var s,r
A:{if(a instanceof A.b9){s=a.b
r=s
break A}if(A.dZ(a)){r=a>>>0
break A}r=A.l(B.cI)}return r},
cu:function cu(a,b,c){this.a=a
this.b=b
this.c=c},
oD:function oD(a){this.a=a
this.b=$},
Jp(a0){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a=new A.cu(a0,A.aN(a0,0,null),0).aQ()
a.toString
a=t.mE.a(a).i(0,"moves")
a.toString
s=t.f
r=s.a(B.k.ak(A.n(a),null))
q=A.d([],t.k9)
a=t.nB
p=A.d([],a)
o=new A.wS()
for(n=r.gae(),n=n.aF(n),B.a.bu(n),m=n.length,l=0;l<n.length;n.length===m||(0,A.o)(n),++l){k=n[l]
j=A.cm(k,null)
if(!(j>=0&&j<5))return A.a(B.af,j)
i=B.af[j]
j=A.d([],a)
h=r.i(0,k)
h.toString
h=s.a(h).gar()
h=h.gu(h)
while(h.k()){g=h.gn()
f=g.a
e=g.b
e.toString
j.push(new A.aD(A.q(e),f,i))}B.a.ah(j,o)
for(h=j.length,d=0;d<j.length;j.length===h||(0,A.o)(j),++d){c=j[d]
if(c.a<0)B.a.j(p,c)
else B.a.j(q,new A.m(i,c.b))}}a=A.T(p,t.EW)
B.a.ah(a,o)
s=a.length
l=0
for(;l<a.length;a.length===s||(0,A.o)(a),++l){b=a[l].b
for(n=p.length,d=0;d<p.length;p.length===n||(0,A.o)(p),++d){m=p[d]
i=m.c
if(m.b===b&&!B.a.q(q,new A.m(i,b)))B.a.j(q,new A.m(i,b))}}return q},
DD(a,b,c){var s=new A.n8(c,A.aR(t.S))
s.kv(a,b,c)
return s},
qj:function qj(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=$},
bE:function bE(a,b){this.a=a
this.b=b},
oW:function oW(a,b,c,d,e,f,g,h,i,j,k){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f
_.r=g
_.w=h
_.x=i
_.y=j
_.z=k
_.Q=0},
wS:function wS(){},
n8:function n8(a,b){var _=this
_.a=a
_.b=b
_.x=_.w=_.r=_.f=_.e=_.d=_.c=$},
n9:function n9(a){this.a=a},
Ey(a){var s,r=A.zP(a,null),q=r.$ti,p=new A.W(r.a(),q.h("W<1>"))
for(r=q.c,s=null;p.k();){s=p.b
if(s==null)s=r.a(s)}s.toString
return s},
zP(a,b){return new A.M(A.Ez(a,b),t.kI)},
Ez(a,b){return function(){var s=a,r=b
var q=0,p=1,o=[],n,m,l,k,j,i,h,g,f,e,d
return function $async$zP(c,a0,a1){if(a0===1){o.push(a1)
q=p}for(;;)switch(q){case 0:f=t.np
e=f.h("a6<z.E>")
d=A.T(new A.a6(new A.dO(new A.lc().d0(s).a,f),f.h("r(z.E)").a(new A.pw()),e),e.h("i.E"))
f=A.J(d)
n=new A.a6(d,f.h("r(1)").a(new A.px()),f.h("a6<1>")).ap(0,null,new A.py(),t.xS)
if(n==null)throw A.e(B.cp)
f=n.a
m=B.b.v(f,0,f.length-10)
f=t.N
e=A.w(f,t.c)
for(l=d.length,k=m.length,j=0;j<d.length;d.length===l||(0,A.o)(d),++j){i=d[j]
h=i.a
if(B.b.J(h,m))e.m(0,B.b.L(h,k),i)}e=new A.pz(e)
l=e.$1("meta.json")
l.toString
g=new A.fl(t.f.a(B.k.ak(B.j.a3(l),null)),new A.hq(),A.d([],t.po),A.d([],t.s))
q=2
return c.b=null,1
case 2:l=n.jz()
l.toString
f=new A.n5(A.w(f,t.yz))
f.ku(B.j.a3(l))
q=3
return c.aS(g.hc(f,e,r))
case 3:q=4
return c.b=g,1
case 4:return 0
case 1:return c.c=o.at(-1),3}}}},
xG(a){var s=a.$ti
return A.bV(a,s.h("fl?(i.E)").a(new A.pA()),s.h("i.E"),t.xF)},
bF:function bF(a,b,c,d,e){var _=this
_.b=a
_.c=b
_.d=c
_.f=d
_.r=e},
fl:function fl(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=$
_.e=d
_.y=_.x=_.w=_.r=_.f=!1
_.Q=null},
pw:function pw(){},
px:function px(){},
py:function py(){},
pz:function pz(a){this.a=a},
ps:function ps(a,b){this.a=a
this.b=b},
pp:function pp(a){this.a=a},
pr:function pr(a){this.a=a},
po:function po(a,b){this.a=a
this.b=b},
pq:function pq(a){this.a=a},
pg:function pg(a,b){this.a=a
this.b=b},
ph:function ph(a,b){this.a=a
this.b=b},
pi:function pi(a){this.a=a},
pj:function pj(){},
pk:function pk(a){this.a=a},
pl:function pl(){},
pm:function pm(a){this.a=a},
pn:function pn(a){this.a=a},
pA:function pA(){},
pv:function pv(a){this.a=a},
pt:function pt(a,b){this.a=a
this.b=b},
pu:function pu(a,b,c,d,e,f,g,h){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f
_.r=g
_.w=h},
mI:function mI(a,b,c){var _=this
_.a=a
_.b=b
_.c=c
_.e=_.d=$
_.f=!1
_.r=$},
DX(a){var s=new A.k8(a,A.w(t.N,t.S))
s.h4(a)
return s},
Fn(a,b,c){var s,r,q,p,o,n,m,l,k,j=t.N,i=A.aR(j),h=t.pC
h.a(a)
j=a==null?null:J.aq(a,j)
if(j!=null)i.F(0,j)
t.ym.a(b)
j=b==null?B.b4:b
s=A.d([],t.J)
h.a(c)
h=J.x(c==null?B.e:c)
r=t.j
while(h.k()){q=h.gn()
p=null
o=!1
n=null
m=!1
if(r.b(q)){l=J.X(q)
if(l.gl(q)===2){k=l.i(q,0)
o=typeof k=="string"
if(o){A.n(k)
p=l.i(q,1)
m=typeof p=="string"
n=k}}}if(m)s.push(new A.m(n,A.n(o?p:J.al(q,1))))}return new A.lE(i,j,s)},
Dp(a){var s
A:{if("TAG"===a||"POS"===a||"MORPH"===a||"LEMMA"===a||"DEP"===a){a.toString
A.n(a)
s=a
break A}s=A.l(A.O("A rule of the pipeline sets "+A.B(a)+", which is not supported",null,null))}return s},
Fl(a){var s=new A.eE(A.d([],t.sn))
s.kY(a)
return s},
k8:function k8(a,b){this.a=a
this.b=b},
lE:function lE(a,b,c){this.a=a
this.b=b
this.c=c},
kt:function kt(a,b,c,d,e){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e},
jH:function jH(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
jl:function jl(a){this.a=a},
mK:function mK(){},
mL:function mL(a){this.a=a},
eE:function eE(a){this.a=a},
tK:function tK(a){this.a=a},
tA:function tA(){},
tB:function tB(){},
tC:function tC(){},
tD:function tD(){},
tE:function tE(){},
tF:function tF(){},
tG:function tG(){},
tH:function tH(){},
tI:function tI(a,b){this.a=a
this.b=b},
tJ:function tJ(a,b){this.a=a
this.b=b},
tx:function tx(a,b){this.a=a
this.b=b},
tw:function tw(a,b){this.a=a
this.b=b},
ty:function ty(a,b){this.a=a
this.b=b},
tv:function tv(a,b){this.a=a
this.b=b},
tz:function tz(a,b){this.a=a
this.b=b},
tu:function tu(a,b){this.a=a
this.b=b},
tL:function tL(a){this.a=a},
Bd(a,b,c,d){var s,r
if(b!=null){s=a.b
s===$&&A.k()
return b.fK(s,d)}r=a.c
if(r==null||r.length!==a.a.length*c)throw A.e(B.cl)
d.$1(r)
return B.e1},
AC(a,b,c){var s,r,q,p,o,n=a.length
if(!(b>=0&&b<n))return A.a(a,b)
s=a[b]
for(r=0,q=1;q<c;++q){p=b+q
if(!(p<n))return A.a(a,p)
o=a[p]
if(o>s){s=o
r=q}}return r},
kw:function kw(a){this.a=a},
pe:function pe(a){this.a=a},
fj:function fj(a,b,c){this.a=a
this.b=b
this.c=c},
pb:function pb(a){this.a=a},
fo:function fo(a,b,c){this.a=a
this.b=b
this.c=c},
pL:function pL(a,b){this.a=a
this.b=b},
kG:function kG(a,b,c,d,e,f){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f},
qk:function qk(a,b){this.a=a
this.b=b},
kh:function kh(a,b,c){this.a=a
this.b=b
this.c=c},
oT:function oT(a){this.a=a},
oU:function oU(a,b){this.a=a
this.b=b},
oV:function oV(a){this.a=a},
cS(a){var s,r,q,p,o,n,m,l=a.length,k=0
for(;;){if(!(k<l)){s=!0
break}if(a.charCodeAt(k)>127){s=!1
break}++k}if(s)return a.toLowerCase()
r=A.T(new A.aI(a),t.V.h("i.E"))
for(l=A.Z(r,0,t.S),q=J.x(l.a),p=l.b,l=new A.y(q,p,A.j(l).h("y<1>")),o="";l.k();){n=l.c
n=n>=0?new A.m(p+n,q.gn()):A.l(A.E())
m=n.b
if(m===931)o+=A.a7(A.GG(r,n.a)?962:963)
else o=m===304?o+"i\u0307":o+A.a7(m).toLowerCase()}return o.charCodeAt(0)==0?o:o},
GG(a,b){var s=new A.uC(a)
return s.$2(b-1,-1)&&!s.$2(b+1,1)},
Jw(a){var s,r,q,p,o,n,m,l,k=A.T(new A.aI(a),t.V.h("i.E")),j=k.length
if(j>=100)return"LONG"
s=new A.as("")
for(r="",q=0,p=0;p<k.length;k.length===j||(0,A.o)(k),++p,r=n){o=k[p]
if(o<128)if(o>=97&&o<=122)n="x"
else if(o>=65&&o<=90)n="X"
else{m=o>=48&&o<=57?"d":A.a7(o)
n=m}else{l=A.a7(o)
m=$.CF()
if(m.b.test(l)){m=$.x7()
n=m.b.test(l)?"X":"x"}else{m=$.CA()
n=m.b.test(l)?"d":l}}q=n===r?q+1:0
if(q<4)s.a+=n}j=s.a
return j.charCodeAt(0)==0?j:j},
BM(a,b,c){var s
if(!A.uy(a))return B.b.v(a,b,c)
s=A.T(new A.aI(a),t.V.h("i.E"))
return A.bv(B.a.a8(s,b,c),0,null)},
uy(a){var s,r
for(s=a.length,r=0;r<s;++r)if((a.charCodeAt(r)&63488)===55296)return!0
return!1},
uC:function uC(a){this.a=a},
kF:function kF(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
qf:function qf(a){this.a=a},
i_:function i_(a,b,c,d,e,f,g){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f
_.r=g
_.z=_.y=_.x=_.w=$},
qr:function qr(a,b){this.a=a
this.b=b},
qs:function qs(a){this.a=a},
Bq(a){var s,r,q,p,o,n=t.N
n=A.w(n,n)
for(s=a.split("|"),r=s.length,q=0;q<r;++q){p=s[q]
o=B.b.aT(p,"=")
if(o>0)n.m(0,B.b.v(p,0,o),B.b.L(p,o+1))}return n},
bf:function bf(a,b){var _=this
_.a=a
_.b=b
_.r=_.f=_.e=_.d=_.c=""
_.w=-1
_.x=null
_.y=!1},
na:function na(a,b){var _=this
_.a=a
_.b=$
_.c=null
_.d=b},
A0(a,b){var s=new A.qt(a,b)
s.kS(a,b)
return s},
A1(a){var s,r,q,p,o
for(s=a.$ti,r=new A.Q(a,a.gl(0),s.h("Q<S.E>")),s=s.h("S.E"),q=-1;r.k();){p=r.d
for(p=J.x(p==null?s.a(p):p);p.k();){o=p.gn()
if(o>q)q=o}}return q+1},
Ab(a,b,c,d){var s=new Float64Array(121),r=new Float64Array(121),q=new Float64Array(0),p=new Float64Array(0),o=new Float64Array(0),n=new Float64Array(0),m=new Float64Array(0),l=new Float64Array(0),k=new Float64Array(0),j=new Float64Array(0),i=new Float64Array(d)
s=new A.t1(a,b,d,i,new Float64Array(d),s,r,q,p,o,n,m,l,k,j)
s.kW(a,b,c,d)
return s},
qt:function qt(a,b){var _=this
_.a=a
_.b=b
_.d=_.c=$},
qu:function qu(){},
qv:function qv(){},
qw:function qw(){},
t1:function t1(a,b,c,d,e,f,g,h,i,j,k,l,m,n,o){var _=this
_.a=a
_.b=b
_.c=c
_.x=_.w=_.r=_.f=_.e=_.d=$
_.y=d
_.z=e
_.Q=f
_.as=g
_.at=h
_.ax=i
_.ay=j
_.ch=k
_.CW=l
_.cx=m
_.cy=n
_.db=o
_.dx=0},
t2:function t2(){},
t3:function t3(){},
EG(a,b,c){var s=t.N,r=t.S
r=new A.pM(a,b,A.w(s,r),A.w(s,r),A.d([],t.o3),A.d([],t.hC))
r.kP(a,b,c)
return r},
pM:function pM(a,b,c,d,e,f){var _=this
_.a=a
_.b=b
_.d=_.c=$
_.e=c
_.f=d
_.r=e
_.w=f},
pP:function pP(){},
pO:function pO(){},
pN:function pN(a){this.a=a},
pQ:function pQ(){},
pR:function pR(){},
k2:function k2(a,b,c,d,e){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e},
o3:function o3(){},
o2:function o2(a,b){this.a=a
this.b=b},
o0:function o0(){},
o1:function o1(){},
o_:function o_(){},
o4:function o4(a){this.a=a},
o5:function o5(){},
bb(a){return B.a.bB(B.aS,new A.o9(a),new A.oa(a))},
ha:function ha(a,b){this.a=a
this.b=b},
ba:function ba(a){this.a=a},
o9:function o9(a){this.a=a},
oa:function oa(a){this.a=a},
o8:function o8(){},
HQ(a,b,c){var s,r,q,p,o,n,m,l,k=A.d([],t.t)
for(s=A.v3(a,b,c),r=s.length,q=0;q<s.length;s.length===r||(0,A.o)(s),++q){p=s[q]
o=c.gaz()
n=o.length
if(!(p>=0&&p<n))return A.a(o,p)
m=o[p]
l=p+1
for(;;){if(!(l<n))return A.a(o,l)
if(!(m<o[l]))break
k.push(m);++m}}return k},
Jb(b0,b1,b2){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9=b0.a1("strong")
a9.toString
s=b1.a1("strong")
s.toString
r=A.HQ(b1,b2,b0)
q=t.N
p=t.L
o=A.w(q,p)
for(n=A.Z(r,0,t.S),m=J.x(n.a),l=n.b,n=new A.y(m,l,A.j(n).h("y<1>")),k=a9.b,a9=a9.c,j=a9.length;n.k();){i=n.c
i=i>=0?new A.m(l+i,m.gn()):A.l(A.E())
h=i.a
g=i.b
if(!(g>=0&&g<j))return A.a(a9,g)
i=k.i(0,a9[g]).split(" ")
f=i.length
e=0
for(;e<f;++e){d=i[e]
if(d.length!==0)J.by(o.aY(d,new A.wx()),h)}}a9=b1.gaz()
n=a9.length
if(!(b2>=0&&b2<n))return A.a(a9,b2)
c=a9[b2]
m=b2+1
if(!(m<n))return A.a(a9,m)
b=a9[m]
m=b1.a1("form")
m.toString
a9=b1.a1("after")
a9.toString
a=new A.ww(a9,m)
a0=A.w(q,t.Ar)
for(a9=s.b,s=s.c,q=s.length,g=c;g<b;g=a1){if(!(g>=0&&g<q))return A.a(s,g)
d=a9.i(0,s[g])
a1=g+1
n=d.length!==0
for(;;){m=!1
if(a1<b)if(n){if(!(a1<q))return A.a(s,a1)
m=a9.i(0,s[a1])===d&&!a.$2(g,a1)}if(!m)break;++a1}if(o.S(d))J.by(a0.aY(d,new A.wy()),new A.iF(g,a1))}a2=b-c
a3=J.eh(a2,p)
for(a9=t.t,a4=0;a4<a2;++a4)a3[a4]=A.d([],a9)
for(a9=new A.aG(a0,a0.$ti.h("aG<1,2>")).gu(0),s=t.zS,q=t.zp;a9.k();){p=a9.d
d=p.a
a5=p.b
p=o.i(0,d)
p.toString
n=A.d([],q)
for(m=J.x(a5);m.k();)n.push((m.gn().a-c)/a2)
m=A.d([],q)
for(l=J.ae(p),k=l.gu(p);k.k();)m.push(k.gn()/r.length)
a6=A.Gz(n,m)
for(n=A.Z(a5,0,s),m=J.x(n.a),k=n.b,n=new A.y(m,k,A.j(n).h("y<1>")),j=a6.length;n.k();){i=n.c
i=i>=0?new A.m(k+i,m.gn()):A.l(A.E())
h=i.a
a7=i.b
if(!(h>=0&&h<j))return A.a(a6,h)
a8=a6[h]
if(a8==null)continue
for(g=a7.a,i=a7.b;g<i;++g){f=g-c
if(!(f>=0&&f<a3.length))return A.a(a3,f)
B.a.j(a3[f],l.i(p,a8))}}}return a3},
Gz(a2,a3){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c=a3.length+1,b=(a2.length+1)*c,a=A.af(b,0,!1,t.i),a0=(a2.length+1)*c,a1=A.af(a0,0,!1,t.S)
for(s=a2.length;s>=0;--s)for(r=a3.length,q=s*c;r>=0;--r){p=q+r
o=a2.length
if(s===o||r===a3.length)continue
n=p+c
m=n+1
if(!(m>=0&&m<b))return A.a(a,m)
l=a[m]
if(!(s<o))return A.a(a2,s)
o=a2[s]
if(!(r<a3.length))return A.a(a3,r)
k=a3[r]
if(!(m<a0))return A.a(a1,m)
j=new A.m(l+Math.abs(o-k),a1[m]+1)
if(!(n>=0&&n<b))return A.a(a,n)
o=a[n]
if(!(n<a0))return A.a(a1,n)
n=a1[n]
m=p+1
if(!(m>=0&&m<b))return A.a(a,m)
l=a[m]
if(!(m<a0))return A.a(a1,m)
m=[new A.m(o,n),new A.m(l,a1[m])]
l=m.length
i=j
h=0
for(;h<l;++h){g=m[h]
o=g.b
n=i.b
if(o<=n)o=o===n&&g.a<i.a
else o=!0
if(o)i=g}B.a.m(a,p,i.a)
B.a.m(a1,p,i.b)}f=A.af(a2.length,null,!1,t.lo)
s=0
r=0
for(;;){if(!(s<a2.length&&r<a3.length))break
p=s*c+r
q=p+c
if(!(q<a0))return A.a(a1,q)
o=a1[q]
if(!(p<a0))return A.a(a1,p)
n=a1[p]
if(o===n){if(!(q<b))return A.a(a,q)
q=a[q]
if(!(p<b))return A.a(a,p)
q=q===a[p]}else q=!1
if(q)++s
else{q=p+1
if(!(q<a0))return A.a(a1,q)
if(a1[q]===n){if(!(q<b))return A.a(a,q)
q=a[q]
if(!(p<b))return A.a(a,p)
q=q===a[p]}else q=!1
e=r+1
if(!q){d=s+1
B.a.m(f,s,r)
s=d}r=e}}return f},
Ig(a){var s=$.Cy(),r=s.a,q=r.get(a)
if(q==null){q=new A.vw(a).$0()
s.$ti.h("1?").a(q)
r.set(a,q)
s=q}else s=q
return s},
I8(a,b,c,d){var s,r,q,p,o,n,m,l,k,j=a.a1("form")
j.toString
s=a.a1("after")
for(r=c.length-2,j=j.c,q=j.length,p=s.b,o=s.c,n=o.length;r>=0;--r){m=c.length
if(!(r<m))return A.a(c,r)
l=!1
if(c[r].length===0){k=r+1
if(!(k<m))return A.a(c,k)
if(c[k].length!==0){m=b+r
if(!(m<q))return A.a(j,m)
if(d.q(0,j[m])){if(!(m<n))return A.a(o,m)
m=B.b.Z(p.i(0,o[m])).length===0}else m=l}else m=l}else m=l
if(m){m=c.length
if(!(r<m))return A.a(c,r)
l=c[r]
k=r+1
if(!(k<m))return A.a(c,k)
B.a.F(l,c[k])}}},
wx:function wx(){},
ww:function ww(a,b){this.a=a
this.b=b},
wy:function wy(){},
vw:function vw(a){this.a=a},
vv:function vv(a){this.a=a},
Iv(a,b){var s=new A.vM()
return s.$2(a,b)||s.$2(b,a)},
q8(a,b,c){var s,r,q=A.qy(a,b,c),p=A.d([],t.t)
for(s=a.b,r=0;r<s;++r)p.push(q.i(0,r))
return p},
zR(a,b){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c=a.a1("text")
c.toString
s=a.a1("after")
s.toString
r=A.d([],t.wF)
for(q=c.b,c=c.c,p=c.length,o=s.b,s=s.c,n=s.length,m=0;m<a.gaU().a.length-1;m=k){l=a.gaz()
k=m+1
j=l.length
if(!(k<j))return A.a(l,k)
i=l[k]
if(!(m<j))return A.a(l,m)
h=l[m]
for(g=h,f=0;g<i;){if(!(g<p))return A.a(c,g)
f+=q.i(0,c[g]).length
if(!(g<n))return A.a(s,g)
e=o.i(0,s[g]);++g
d=g-h
l=!1
if(g<i){if(d>2){j=$.Cb()
j=j.b.test(e)}else j=!1
if(!j){if(d>=30){l=$.Ca()
l=l.b.test(e)}else l=!1
l=!l&&d<60}}if(l)continue
B.a.j(r,new A.iM(h,f,g))
h=g
f=0}}return r},
vM:function vM(){},
pY:function pY(a,b,c,d,e,f,g,h,i){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f
_.x=_.w=_.r=$
_.y=g
_.z=h
_.Q=$
_.as=i
_.at=0},
qa:function qa(){},
qb:function qb(){},
qc:function qc(a){this.a=a},
qd:function qd(a,b,c){this.a=a
this.b=b
this.c=c},
pZ:function pZ(a){this.a=a},
q_:function q_(a){this.a=a},
q2:function q2(){},
q3:function q3(){},
q1:function q1(a){this.a=a},
q4:function q4(){},
q5:function q5(){},
q6:function q6(){},
q7:function q7(a,b){this.a=a
this.b=b},
q9:function q9(){},
q0:function q0(){},
Ea(a){var s=t.N,r=t.a
r=new A.da(null,B.eF,A.w(s,r),A.w(s,r))
r.kJ(a)
return r},
oJ(a){var s
if(a==null||a==="original")return null
s=$.zy.i(0,a)
if(s==null){s=new A.oK(a).$0()
$.zy.m(0,a,s)}return s},
v3(a,b,c){var s,r,q,p,o,n,m,l=a.gaU().i(0,b),k=a.a
if(k.y!=="bible"||k.z==c.a.z)return c.e2(l)
s=B.b.J(l,"PSA.")&&B.b.aD(l,".1")?B.b.v(l,0,l.length-1)+"0":null
r=A.aR(t.S)
q=A.d([],t.s)
if(s!=null&&a.e2(s).length===0)B.a.F(q,A.Bm(s,k,c.a))
B.a.F(q,A.Bm(l,k,c.a))
k=q.length
p=0
for(;p<q.length;q.length===k||(0,A.o)(q),++p){o=q[p]
n=c.e2(o)
A:{if(n.length<=0&&B.b.J(o,"PSA.")&&B.b.aD(o,".0")){m=c.e2(B.b.v(o,0,o.length-1)+"1")
break A}m=n
break A}r.F(0,m)}k=A.T(r,r.$ti.c)
return k},
Bm(a,b,c){var s,r,q,p,o,n,m,l
if(b.y!=="bible"||b.z==c.z)return A.d([a],t.s)
s=A.oJ(c.z)
r=A.oJ(b.z)
q=r==null?null:r.jK(a)
if(q==null)q=A.d([a],t.s)
r=t.s
p=A.d([],r)
for(o=J.x(q),n=s==null;o.k();){m=o.gn()
l=n?null:s.j2(m)
B.a.F(p,l==null?A.d([m],r):l)}return p},
da:function da(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
oH:function oH(){},
oI:function oI(){},
oK:function oK(a){this.a=a},
zB(a){var s,r,q,p=A.n(a.i(0,"id")),o=A.n(a.i(0,"title")),n=A.b6(a.i(0,"author")),m=A.b6(a.i(0,"edition")),l=A.n(a.i(0,"language")),k=A.bb(A.n(a.i(0,"licence"))),j=A.n(a.i(0,"attribution")),i=A.n(a.i(0,"source")),h=A.b6(a.i(0,"revision")),g=A.b6(a.i(0,"references"))
if(g==null)g="plain"
s=A.b6(a.i(0,"numbering"))
r=A.d([],t.s)
q=t.pC.a(a.i(0,"notes"))
q=q==null?null:J.aq(q,t.N)
if(q!=null)B.a.F(r,q)
return new A.aE(p,o,n,m,l,k,j,i,h,g,s,r)},
ca(a){var s=t.s,r=t.N
return new A.kg(a,A.d([],s),A.d([],s),A.d([],t.t),A.w(r,t.S),A.ay(["text",A.d([],s),"after",A.d([],s)],r,t.a),A.d([],t.AK))},
oL(a,b){var s,r,q=t.s,p=A.d([],q),o=A.d([],q),n=A.d([],t.t),m=t.N
q=A.ay(["text",A.d([],q),"after",A.d([],q)],m,t.a)
s=A.d([],t.AK)
r=b==null?a.a:b
s=new A.kg(r,p,o,n,A.w(m,t.S),q,s)
s.kK(a,b)
return s},
zA(a,b){var s
for(s=J.X(a);s.gl(a)<b;)s.j(a,"")},
yg(a,b,c){var s,r,q=new A.ce(A.d([],t.k)),p=c.length+1,o=new Uint32Array(p)
for(s=0;s<c.length;){q.j(0,B.l.M(c[s]));++s
r=q.gl(0)
if(!(s<p))return A.a(o,s)
o[s]=r}a.m(0,b+".o",J.eT(B.n.gA(o)))
a.m(0,b+".s",q.bt())},
GW(a5,a6,a7,a8){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2=J.ae(a7),a3=a2.cb(a7),a4=A.T(a3,A.j(a3).c)
B.a.bu(a4)
a3=A.w(t.N,t.S)
for(s=0;s<a4.length;++s)a3.m(0,a4[s],s)
r=a2.gl(a7)
q=new Uint32Array(r)
p=a4.length
o=new Uint32Array(p)
for(s=0;s<a2.gl(a7);++s){n=a3.i(0,a2.i(a7,s))
n.toString
if(!(s<r))return A.a(q,s)
q[s]=n
if(!(n<p))return A.a(o,n)
m=o[n]
if(!(n<p))return A.a(o,n)
o[n]=m+1}A.yg(a5,a6,a4)
a3=a4.length<=65536?J.eT(B.p.gA(new Uint16Array(A.ak(q)))):J.eT(B.n.gA(q))
a5.m(0,a6+".c",a3)
if(!a8)return
a3=a4.length
n=a3+1
l=new Uint32Array(n)
for(s=0;s<a3;s=k){k=s+1
m=l[s]
if(!(s<p))return A.a(o,s)
j=o[s]
if(!(k<n))return A.a(l,k)
l[k]=m+j}i=new Uint32Array(A.ak(l))
a2=a2.gl(a7)
h=new Uint32Array(a2)
for(a3=i.length,p=i.$flags|0,s=0;s<r;++s){m=q[s]
if(!(m<a3))return A.a(i,m)
j=i[m]
p&2&&A.f(i)
i[m]=j+1
if(!(j<a2))return A.a(h,j)
h[j]=s}g=new A.ce(A.d([],t.k))
f=new Uint8Array(20480)
a3=a4.length+1
e=new Uint32Array(a3)
for(d=0;d<a4.length;d=r){if(!(d<n))return A.a(l,d)
s=l[d]
r=d+1
c=0
b=0
for(;;){if(!(d<a4.length))return A.a(a4,d)
if(a4[d].length!==0){if(!(r<n))return A.a(l,r)
p=s<l[r]}else p=!1
if(!p)break
if(!(s<a2))return A.a(h,s)
a=h[s]
a0=a-c
for(;a0>=128;b=a1){a1=b+1
if(!(b>=0&&b<20480))return A.a(f,b)
f[b]=a0&127|128
a0=B.c.K(a0,7)}a1=b+1
if(!(b>=0&&b<20480))return A.a(f,b)
f[b]=a0
if(a1>20475){g.j(0,new Uint8Array(A.ak(A.aj(f,0,a1))))
b=0}else b=a1;++s
c=a}g.j(0,new Uint8Array(A.ak(A.aj(f,0,b))))
p=g.gl(0)
if(!(r<a3))return A.a(e,r)
e[r]=p}a5.m(0,a6+".n",J.eT(B.n.gA(o)))
a5.m(0,a6+".p",J.eT(B.n.gA(e)))
a5.m(0,a6+".d",g.bt())},
Eb(a){return A.cw(t.p.a(a))},
cw(a){var s,r,q,p,o,n
if($.yz()!==B.P)throw A.e(A.aF("big-endian host"))
if(a.length<12||B.a6.a3(A.aj(a,0,8))!=="FOLIO1\n\n")throw A.e(B.ch)
s=B.c.B(a.byteOffset,4)===0?a:new Uint8Array(A.ak(a))
r=12+A.aN(s,0,null).getUint32(8,!0)
if(r>s.length)throw A.e(B.aA)
q=t.f
p=q.a(B.k.ak(B.j.a3(A.aj(s,12,r)),null))
o=q.a(p.i(0,"sections"))
n=t.N
return new A.bu(A.zB(q.a(p.i(0,"info"))),A.q(p.i(0,"tokens")),J.aq(t.W.a(p.i(0,"layers")),n),new A.oR(o,(r+3&4294967292)>>>0,s),A.w(n,t.vt))},
aE:function aE(a,b,c,d,e,f,g,h,i,j,k,l){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f
_.r=g
_.w=h
_.x=i
_.y=j
_.z=k
_.Q=l},
aQ:function aQ(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
kg:function kg(a,b,c,d,e,f,g){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f
_.r=g},
oO:function oO(){},
oP:function oP(){},
oQ:function oQ(){},
oN:function oN(a,b,c){this.a=a
this.b=b
this.c=c},
oM:function oM(){},
pJ:function pJ(a,b){this.a=a
this.b=b
this.c=$},
fc:function fc(a,b,c){this.b=a
this.c=b
this.d=c},
bu:function bu(a,b,c,d,e){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.y=_.x=_.w=_.r=_.f=$},
oR:function oR(a,b,c){this.a=a
this.b=b
this.c=c},
oS:function oS(a,b){this.a=a
this.b=b},
Jh(a,b){var s,r,q,p,o
if(b==="bible"){s=$.Cw().aW(a)
if(s==null)r=null
else{q=s.b
if(1>=q.length)return A.a(q,1)
q=q[1]
q.toString
p=$.yF()
o=A.t("[\\s.]",!0,!1,!1)
r=p.i(0,A.Y(q,o,"").toLowerCase())}if(r!=null){q=A.d([r],t.s)
p=s.b
if(2>=p.length)return A.a(p,2)
o=p[2]
if(o!=null)q.push(o)
if(3>=p.length)return A.a(p,3)
p=p[3]
if(p!=null)q.push(p)
return B.a.T(q,".")}}q=B.b.Z(A.Y(a,"\xa7",""))
p=A.t("[\\s,:.]+",!0,!1,!1)
return A.Y(q,p,".")},
JI(a){var s,r,q=null,p=a.split("."),o=B.a.aT($.x8(),B.a.gE(p))+1
if(o===0||p.length!==3)return q
if(1>=p.length)return A.a(p,1)
s=A.ep(p[1],q)
if(2>=p.length)return A.a(p,2)
r=A.ep(p[2],q)
return s==null||r==null?q:o*1e6+s*1000+r},
BS(a){var s,r,q=B.c.I(a,1e6)
if(q<1||q>$.x8().length)return null
s=$.x8()
r=q-1
if(!(r>=0&&r<s.length))return A.a(s,r)
return s[r]+"."+B.c.B(B.c.I(a,1000),1000)+"."+B.c.B(a,1000)},
Iu(a,b){var s,r,q,p,o,n,m,l,k
if(b!=="bible"&&b!=="commentary")return A.cT(a,A.t("\\.?\\bhead\\d*$",!0,!1,!1),t.A.a(t.I.a(new A.vK())),null)
s=new A.vL()
r=a.split("-")
q=r.length
if(q!==2)return s.$1(a)
if(0>=q)return A.a(r,0)
p=r[0].split(".")
if(1>=q)return A.a(r,1)
o=A.d(r[1].split("."),t.s)
q=o.length
n=q-1
m=p.length
l=0
for(;;){k=!1
if(l<n)if(l<m){k=p[l]
if(!(l<q))return A.a(o,l)
k=k===o[l]}if(!k)break;++l}q=r.length
if(0>=q)return A.a(r,0)
n=A.B(s.$1(r[0]))
if(l===0){if(1>=q)return A.a(r,1)
q=s.$1(r[1])}else q=A.aK(o,l,null,t.N).T(0,":")
return n+"\u2013"+A.B(q)},
vK:function vK(){},
vL:function vL(){},
Ev(a){var s,r,q,p,o=A.d([],t.s)
for(s=a.length,r=0,q=0;q<a.length;a.length===s||(0,A.o)(a),++q,r=p){p=a[q]
B.a.j(o,B.c.dh(p-r,36))}return B.a.T(o," ")},
zM(a){return new A.M(A.Eu(a),t.CC)},
Eu(a){return function(){var s=a
var r=0,q=2,p=[],o,n,m,l
return function $async$zM(b,c,d){if(c===1){p.push(d)
r=q}for(;;)switch(r){case 0:if(s.length===0){r=1
break}o=s.split(" "),n=o.length,m=0,l=0
case 3:if(!(l<n)){r=5
break}m+=A.cm(o[l],36)
r=6
return b.b=m,1
case 6:case 4:++l
r=3
break
case 5:case 1:return 0
case 2:return b.c=p.at(-1),3}}}},
Jv(c5,c6){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8,b9=null,c0="^[GH]\\d+",c1=t.S,c2=t.kR,c3=A.w(c1,c2),c4=c6.a1("strong")
c4.toString
s=c6.a1("lemma~")
s.toString
for(r=c6.gdU(),q=r.length,p=t.or,o=t.N,n=s.b,s=s.c,m=s.length,l=c4.b,c4=c4.c,k=c4.length,j=0;j<r.length;r.length===q||(0,A.o)(r),++j){i=r[j]
if(i.a!=="sense")continue
h=c6.d6(i.b)
g=c6.gaz()
if(!(h<g.length))return A.a(g,h)
f=g[h]
g=A.aR(o)
if(!(f<k))return A.a(c4,f)
e=l.i(0,c4[f]).split(" ")
d=e.length
c=0
for(;c<d;++c){b=e[c]
a=A.t(c0,!0,!1,!1).aW(b)
if(a==null)a=b9
else{a=a.b
if(0>=a.length)return A.a(a,0)
a=a[0]}g.j(0,a==null?"":a)}e=g.$ti
d=e.h("r(1)").a(new A.wU())
a=A.k5(o)
a.F(0,new A.a6(g,d,e.h("a6<1>")))
if(!(f<m))return A.a(s,f)
a.j(0,n.i(0,s[f]))
g=i.d
e=g.i(0,"places")
e=A.zM(e==null?"":e)
d=e.$ti
e=new A.W(e.a(),d.h("W<1>"))
d=d.c
while(e.k()){a0=e.b
if(a0==null)a0=d.a(a0)
a1=B.c.I(a0,1000)
a2=c3.i(0,a1)
if(a2==null){a2=A.d([],p)
c3.m(0,a1,a2)
a1=a2}else a1=a2
B.a.j(a1,new A.eG([B.c.B(a0,1000),h,a,g]))}}c4=c5.b
a3=A.af(c4,"",!1,o)
a4=A.af(c4,"",!1,o)
a5=c5.a1("strong")
a6=c5.a1("lemma~")
for(s=t.dI,r=a5==null,q=a6==null,o=t.t,a7=0;n=c5.gaU(),a7<n.a.length-1;++a7){a8=A.JI(n.i(0,a7))
a9=a8==null?b9:c3.i(0,a8)
if(a9==null)continue
n=c5.gaz()
m=n.length
if(!(a7<m))return A.a(n,a7)
b0=n[a7]
l=a7+1
if(!(l<m))return A.a(n,l)
b1=n[l]
b2=A.w(c1,c2)
for(n=a9.length,j=0;j<a9.length;a9.length===n||(0,A.o)(a9),++j){b3=a9[j]
m=b3.a[1]
l=b2.i(0,m)
if(l==null){l=A.d([],p)
b2.m(0,m,l)
m=l}else m=l
B.a.j(m,b3)}for(n=new A.d9(b2,b2.r,b2.e,b2.$ti.h("d9<2>"));n.k();){m=n.d
l=J.ae(m)
l.ah(m,new A.wV())
b4=l.gE(m).a[2]
k=A.d([],o)
for(b5=b0;b5<b1;++b5){if(r)g=b9
else{g=a5.b
e=a5.c
if(!(b5<e.length))return A.a(e,b5)
e=g.i(0,e[b5])
g=e}if(g==null)g=""
g=A.t(c0,!0,!1,!1).aW(g)
if(g==null)g=b9
else{g=g.b
if(0>=g.length)return A.a(g,0)
g=g[0]}if(!b4.q(0,g==null?"":g)){if(q)g=b9
else{g=a6.b
e=a6.c
if(!(b5<e.length))return A.a(e,b5)
e=g.i(0,e[b5])
g=e}g=b4.q(0,g==null?"":g)}else g=!0
if(g)k.push(b5)}if(k.length===0)continue
for(g=A.Z(m,0,s),e=J.x(g.a),d=g.b,g=new A.y(e,d,A.j(g).h("y<1>"));g.k();){b6={}
a=g.c
a=a>=0?new A.m(d+a,e.gn()):A.l(A.E())
b6.a=null
b7=a.a
b6.a=a.b
if(k.length===l.gl(m)){if(!(b7>=0&&b7<k.length))return A.a(k,b7)
b8=k[b7]}else b8=B.a.bF(k,new A.wW(b6,b0))
if(!(b8>=0&&b8<c4))return A.a(a3,b8)
if(a3[b8].length!==0)continue
a=b6.a.a[3].i(0,"gloss")
B.a.m(a3,b8,a==null?"":a)
a=b6.a.a[3].i(0,"domain")
B.a.m(a4,b8,a==null?"":a)}}}return new A.iE(a4,a3)},
wU:function wU(){},
wV:function wV(){},
wW:function wW(a,b){this.a=a
this.b=b},
wZ(a,b){var s,r,q,p,o,n,m,l=$.CM().i(0,A.mz(b))
if(l==null)l=$.CH()
s=l.length
r=t.I
q=t.A
p=a
o=0
for(;o<l.length;l.length===s||(0,A.o)(l),++o){n={}
m=l[o]
n.a=null
n.a=m.b
p=A.cT(p,m.a,q.a(r.a(new A.x_(n))),null)}return p.length===0?a:p},
j3(a){var s,r,q,p=A.d([],t.cI)
for(s=a.length,r=0;r<s;++r){q=a[r]
p.push(new A.m(A.t(q.a,!0,!1,!0),q.b))}return p},
x_:function x_(a){this.a=a},
JH(a,b){var s,r=A.mz(b)
A:{if("greek"===r&&b!=="cop"){s=A.Gw(a)
break A}if("arabic"===r){s=A.FT(a,B.hA.q(0,b))
break A}s=null
break A}return s},
Gw(a2){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0=new A.as(""),a1=A.d([],t.Cp)
for(s=A.e2(a2),r=s.length,q=t.S,p=0;p<s.length;s.length===r||(0,A.o)(s),++p){o=s[p]
if(A.j7(o)!==0&&a1.length!==0)B.a.gD(a1).b.j(0,o)
else B.a.j(a1,new A.m(A.a7(o),A.aR(q)))}for(s=A.Z(a1,0,t.es),r=J.x(s.a),q=s.b,s=new A.y(r,q,A.j(s).h("y<1>"));s.k();){n=s.c
n=n>=0?new A.m(q+n,r.gn()):A.l(A.E())
m=n.a
l=n.b
k=l.a
j=l.b
i=k.toLowerCase()
n=m+1
h=a1.length
if(n<h){if(!(n>=0))return A.a(a1,n)
g=a1[n]}else g=null
f=B.eC.i(0,i)
if(f==null){a0.a+=k
continue}h=new A.uw(a1)
if(i==="\u03b3"&&g!=null&&B.b.q("\u03b3\u03ba\u03be\u03c7",g.a.toLowerCase()))f="n"
e=m-1
if(h.$1(e)){if(!(e>=0&&e<a1.length))return A.a(a1,e)
d=B.b.q("\u03b1\u03b5\u03b7\u03bf",a1[e].a.toLowerCase())&&!j.q(0,776)}else d=!1
if(i==="\u03c5")if(!d)c=(g==null?null:g.a.toLowerCase())==="\u03b9"&&!g.b.q(0,776)
else c=!0
else c=!1
if(c)f="u"
if(!j.q(0,788))b=h.$1(m)&&!h.$1(e)&&h.$1(n)&&g.b.q(0,788)
else b=!0
a=h.$1(m)&&h.$1(e)&&j.q(0,788)
if(i==="\u03c1"&&b)f="rh"
else if(b&&!a)f="h"+f
if(k===i)n=f
else{if(0>=f.length)return A.a(f,0)
n=f[0].toUpperCase()+B.b.L(f,1)}a0.a+=n}s=a0.a
return s.charCodeAt(0)==0?s:s},
FT(a,b){return new A.ai(A.d(a.split(" "),t.s),t.ff.a(new A.u8(b)),t.zK).T(0," ")},
FU(b8,b9){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5=null,b6=1617,b7=A.d([],t.bO)
for(s=new A.fi(b8),r=t.S;s.k();){q=s.d
if(q===1600||q===8204)continue
if(A.j7(q)!==0&&b7.length!==0)B.a.gD(b7).b.j(0,q)
else B.a.j(b7,new A.m(q,A.aR(r)))}p=B.a.aN(b7,new A.u7())
o=new A.as("")
for(s=A.Z(b7,0,t.vX),r=J.x(s.a),n=s.b,s=new A.y(r,n,A.j(s).h("y<1>")),m=t.s,l=!p,k="",j=!1,i=!1;s.k();){h=s.c
h=h>=0?new A.m(n+h,r.gn()):A.l(A.E())
g=h.a
f=h.b
e=f.a
d=f.b
c=""
b=!1
a=!1
if(j){j=b
continue}h=g+1
a0=h===b7.length
a1=A.d([],m)
for(a2=d.gu(d);a2.k();){a3=B.b3.i(0,a2.gn())
if(a3!=null)a1.push(a3)}a4=B.a.bD(a1)
a5=d.q(0,1648)?"\u0101":""
a6=d.q(0,1618)||d.q(0,1761)
if(a0)a7=b5
else{if(!(h>=0&&h<b7.length))return A.a(b7,h)
a7=b7[h]}h=g+2
a1=b7.length
if(h<a1){if(!(h>=0))return A.a(b7,h)
a8=b7[h]}else a8=b5
a9=e===1575||e===1649
if(a9&&p&&a4.length===0&&a7!=null){h=!1
if(a7.a===1604)if(a8!=null){h=a7.b
if(!(h.q(0,1618)||h.q(0,1761)))h=h.a===0&&a8.b.q(0,b6)
else h=!0}if(h){h=a8.b
if(h.q(0,b6)){a1=B.b2.i(0,a8.a)
b0=a1==null?"l":a1}else b0="l"
if(g===0)o.a+="a"
a1=a8.a===1604&&h.q(0,b6)?"l":b0+"-"
o.a+=a1
i=h.q(0,b6)
k=c
j=!0
continue}h=a7.b
if(h.q(0,1618)||h.q(0,1761)){if(g===0){h=a8==null?b5:a8.b.q(0,1615)
h=h===!0?"u":"i"
o.a+=h}j=b
k=c
continue}}if(a9){if(g===0){h=a4.length!==0?a4:"a"
o.a+=h}else{h=k==="a"
if(h||l){a1=o.a
b1=a1.charCodeAt(0)==0?a1:a1
o.a=""
o.a=h?B.b.v(b1,0,b1.length-1)+"\u0101":b1+"\u0101"}}j=b
k=c
continue}if(e===1570){h=g===0?"\u0101":"\u02be\u0101"
o.a+=h
j=b
k=c
continue}if(e===1609){h=o.a
b1=h.charCodeAt(0)==0?h:h
o.a=""
o.a=k==="a"?B.b.v(b1,0,b1.length-1)+"\u0101":b1+"\u0101"
j=b
k=c
continue}b2=B.b2.i(0,e)
if(b2==null){h=A.a7(e)
o.a+=h
j=b
k=c
continue}h=a4.length===0
b3=!1
if(h)if(a5.length===0){if(!d.q(0,b6))if(!a6)if(!(e===1608&&k==="u"))a1=(e===1610||e===1740)&&k==="i"
else a1=!0
else a1=b3
else a1=b3
b3=a1}if(b3){h=o.a
b1=h.charCodeAt(0)==0?h:h
o.a=""
h=B.b.v(b1,0,b1.length-1)
o.a=h+(k==="u"?"\u016b":"\u012b")
j=b
k=c
continue}if(b9){b4=B.eI.i(0,e)
b2=b4==null?b2:b4}if(e===1577)if(h)b2=p?"h":"a"
else b2="t"
h=o.a+=b2
if(d.q(0,b6)&&!i)h=o.a=h+b2
a1=!1
if(e===1604)if(d.q(0,b6))if(d.q(0,1614))if((a7==null?b5:a7.a)===1607)if(g>0){a1=g-1
if(!(a1<b7.length))return A.a(b7,a1)
a1=b7[a1].a===1604}if(a1){o.a=h+"\u0101"
i=a
j=b
k=c
continue}a1=a5.length===0
h+=a1?a4:""
o.a=h
o.a=h+a5
k=a1&&!a0?a4:""
i=a
j=b}s=o.a
return s.charCodeAt(0)==0?s:s},
uw:function uw(a){this.a=a},
u8:function u8(a){this.a=a},
u7:function u7(){},
IN(a){return t.AW.a(a).a1("lemma~")!=null},
qy(a,b,c){var s=a.a1("form")
s.toString
s=new A.qx(s,c?a.a1("lemma~"):null)
s.kT(a,b,c)
return s},
BT(a,b){var s
if(A.mz(b)==="arabic"){s=A.t("^[\u0648\u0641]?(?:\u0627\u0644|\u0644\u0644)(?=.{2})",!0,!1,!1).aW(a)
return s==null?a:B.b.L(a,s.gbS())}return a.length>6?B.b.v(a,0,6):a},
qx:function qx(a,b){var _=this
_.a=a
_.b=b
_.d=_.c=$},
qz:function qz(a){this.a=a},
qA:function qA(a){this.a=a},
Bx(b4,b5){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1=A.cr(A.ca(b5)),b2=A.J(b4),b3=new J.b0(b4,b4.length,b2.h("b0<1>"))
if(!b3.k())throw A.e(B.az)
s=b3.d
if(s==null)s=b2.c.a(s)
r=t.s
q=A.d(A.Y(s,"\ufeff","").split("\t"),r)
p=new A.wg(q)
o=p.$1("ref")
n=p.$1("text")
m=p.$1("after")
if(o<0||n<0||m<0)throw A.e(B.cA)
s=p.$1("strongnumberx")
if(typeof s!=="number")return s.dm()
l=s>=0
s=t.N
k=t.S
j=A.w(s,k)
i=(l?B.eD:B.eJ).gar()
i=i.gu(i)
while(i.k()){h=i.gn()
g=p.$1(h.b)
if(g>=0)j.m(0,h.a,g)}f=l?p.$1("lang"):-1
e=p.$1("xml:id")
i=p.$1("subjref")
d=A.ay(["subject",i,"refers",p.$1(l?"participantref":"referent"),"frame",p.$1("frame")],s,k)
d.pG(0,new A.wd(e))
c=A.w(s,k)
k=A.w(s,t.a)
for(i=new A.ej(d,d.r,d.e,A.j(d).h("ej<1>"));i.k();)k.m(0,i.d,A.d([],r))
for(r=f>=0,i=j.$ti.h("d8<1,2>"),h=b1.a,b=e>=0,b2=b2.c,a=h.f,a0=null;b3.k();){a1=b3.d
a2=a1==null
if(J.L(a2?b2.a(a1):a1)===0)continue
a3=J.yY(a2?b2.a(a1):a1,"\t")
a1=a3.length
a2=q.length
if(a1!==a2){b1.aK("row with "+a1+" instead of "+a2+" cells")
continue}if(n>>>0!==n||n>=a1)return A.a(a3,n)
if(a3[n].length===0){b1.aK("unwritten word (elided article) left out")
continue}if(o>>>0!==o||o>=a1)return A.a(a3,o)
a1=B.a.gE(a3[o].split("!"))
a2=A.t("[ :]",!0,!1,!1)
a4=A.Y(a1,a2,".")
if(a4!==a0){h.cD(a4)
a0=a4}if(b){if(e>>>0!==e||e>=a3.length)return A.a(a3,e)
a1=a3[e]
a2=a.i(0,"text")
a2.toString
c.m(0,a1,J.L(a2))}d.a_(0,new A.we(k,a3))
a1=a3.length
if(n>>>0!==n||n>=a1)return A.a(a3,n)
a2=a3[n]
if(l){if(m>>>0!==m||m>=a1)return A.a(a3,m)
a1=A.Gx(a3[m])}else{if(m>>>0!==m||m>=a1)return A.a(a3,m)
a1=B.b.Z(a3[m])+" "}a5=A.w(s,s)
for(a6=new A.d8(j,j.r,j.e,i);a6.k();){a7=a6.d
a8=a7.a
a9=a7.b
b0=a3.length
if(a8==="strong"){if(!(a9>=0&&a9<b0))return A.a(a3,a9)
a9=a3[a9]
a9=A.HF(a9,l?"H":"G")}else{if(!(a9>=0&&a9<b0))return A.a(a3,a9)
a9=a3[a9]}a5.m(0,a8,a9)}if(r){if(f>>>0!==f||f>=a3.length)return A.a(a3,f)
a6=a3[f]==="A"}else a6=!1
if(a6)a5.m(0,"lang","arc")
h.cc(a2,a1,a5)}k.a_(0,new A.wf(b1,c))
return b1},
AV(a,b){var s,r,q,p,o,n=A.d([],t.t)
for(s=B.b.bK(a,A.t("[ ;]+",!0,!1,!1)),r=s.length,q=0;q<s.length;s.length===r||(0,A.o)(s),++q){p=s[q]
o=b.i(0,p)
if(o==null)o=b.i(0,"o"+p)
if(o!=null)n.push(o)}return B.a.T(n," ")},
Gr(a,b){var s,r,q,p,o,n,m=A.d([],t.s)
for(s=A.t("(A\\w+):([^:]*?)(?=[; ]*(?:A\\w+:|$))",!0,!1,!1).am(0,a),s=new A.b_(s.a,s.b,s.c),r=t.F;s.k();){q=s.d
p=(q==null?r.a(q):q).b
if(2>=p.length)return A.a(p,2)
o=p[2]
o.toString
n=A.AV(o,b)
if(n.length!==0){if(1>=p.length)return A.a(p,1)
p=p[1]
m.push(A.B(p)+":"+A.Y(n," ",","))}}return B.a.T(m," ")},
Gx(a){return A.cT(A.Y(a,"\u05c0","\u05c0 "),A.t("[\u05e1\u05e4]",!0,!1,!1),t.A.a(t.I.a(new A.uz())),null)},
HF(a,b){return A.cT(a,A.t("\\d+",!0,!1,!1),t.A.a(t.I.a(new A.uU(b))),null)},
IW(b5,b6){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1=A.cr(A.ca(b6)),b2=t.N,b3=A.w(b2,t.qT),b4=A.d([],t.iI)
for(s=b5.length,r=t.s,q=t.fD,p=t.vQ,o=0;o<b5.length;b5.length===s||(0,A.o)(b5),++o){n=b5[o]
m=A.d([],p)
for(l=n.a.split("\n"),k=l.length,j=0;j<k;++j){i=l[j]
if(i.length===0)continue
h=A.d(i.split(" "),r)
g=h.length
if(g<9){b1.aK("analysis with "+g+" instead of 9 fields left out")
continue}f=A.w(b2,b2)
f.m(0,"lemma",B.a.bD(B.a.a8(h,6,g-2)))
if(1>=h.length)return A.a(h,1)
g=B.eq.i(0,h[1])
if(g==null){if(1>=h.length)return A.a(h,1)
g=h[1]}f.m(0,"pos",g)
if(2>=h.length)return A.a(h,2)
g=h[2]
f.m(0,"morph",g==="--------"?"":g)
if(B.a.gD(h)!=="morpheus")f.m(0,"guess","yes")
if(4>=h.length)return A.a(h,4)
B.a.j(m,new A.m(h[4],f))
if(4>=h.length)return A.a(h,4)
g=A.AX(h[4])
e=b3.i(0,g)
if(e==null){e=A.w(b2,q)
b3.m(0,g,e)
g=e}else g=e
g.bW(f.p(0),new A.w9(f),new A.wa(f))}B.a.j(b4,m)}s=A.w(b2,t.yz)
for(q=new A.aG(b3,b3.$ti.h("aG<1,2>")).gu(0);q.k();){p=q.d
d=p.a
p=p.b.gbG()
p=p.bF(p,new A.wb())
l=A.k4(null,null,b2,b2)
l.F(0,p.b)
l.m(0,"guess","yes")
s.m(0,d,l)}for(b2=b5.length,q=t.F,p=b1.a,l=t.o,c=0,o=0;o<b5.length;b5.length===b2||(0,A.o)(b5),++o,c=a0){b=A.HI(b5[o],b1)
k=A.d([],r)
for(g=b.length,j=0;j<b.length;b.length===g||(0,A.o)(b),++j){f=b[j]
for(f=$.eS().am(0,f.b),f=new A.b_(f.a,f.b,f.c);f.k();){a=f.d
e=(a==null?q.a(a):a).b
if(0>=e.length)return A.a(e,0)
e=e[0]
e.toString
k.push(e)}}a0=c+1
if(!(c<b4.length))return A.a(b4,c)
a1=b4[c]
g=A.d([],r)
for(f=k.length,j=0;j<k.length;k.length===f||(0,A.o)(k),++j)g.push(A.dv(k[j],"grc"))
k=A.d([],r)
for(f=a1.length,j=0;j<a1.length;a1.length===f||(0,A.o)(a1),++j)k.push(A.dv(a1[j].a,"grc"))
a2=A.FR(g,k)
for(k=b.length,g=a2.length,a3=0,j=0;j<b.length;b.length===k||(0,A.o)(b),++j){f=b[j]
a4=f.b
e=A.d([],l)
for(a5=$.eS().am(0,a4),a5=new A.b_(a5.a,a5.b,a5.c);a5.k();a3=a9){a=a5.d
a6=(a==null?q.a(a):a).b
a7=a6.index
a8=a6[0].length
a9=a3+1
if(!(a3>=0&&a3<g))return A.a(a2,a3)
b0=a2[a3]
A:{if(b0!=null){if(b0>>>0!==b0||b0>=a1.length)return A.a(a1,b0)
a6=a1[b0].b
break A}if(0>=a6.length)return A.a(a6,0)
a6=a6[0]
a6.toString
a6=s.i(0,A.AX(a6))
if(a6==null)a6=B.B
break A}e.push(new A.cD(a7+a8,a6,a7))}A.j8(p,f.a,a4,e,B.G)}}return b1},
AX(a){var s=A.e2(a.toLowerCase()),r=A.J(s)
return A.bv(new A.ai(s,r.h("b(1)").a(new A.uJ()),r.h("ai<1,b>")),0,null)},
HI(a0,a1){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d=a0.b,c=$.yF(),b=A.t("[\\s.]",!0,!1,!1),a=c.i(0,A.Y(d,b,"").toLowerCase())
d=a==null?d:a
s=A.d([],t.s0)
for(c=a0.c.split("\n"),b=c.length,r=t.s,q=0;q<b;++q){p=c[q]
if(p.length===0)continue
o=B.b.aT(p," ")
n=B.b.v(p,0,o<0?0:o).split(".")
m=n.length
if(m!==3){a1.aK("line without a reference left out")
continue}l=!0
if(s.length!==0){k=B.a.gD(s)
if(1>=m)return A.a(n,1)
if(k.a===n[1]){l=B.a.gD(s)
if(2>=m)return A.a(n,2)
l=l.b!==n[2]}}if(l){if(1>=m)return A.a(n,1)
l=n[1]
if(2>=m)return A.a(n,2)
B.a.j(s,new A.aD(l,n[2],A.d([],r)))}j=B.b.L(p,o+1)
m=A.t("^[A-Za-z]+$",!0,!1,!1)
if(m.b.test(j))a1.aK("word in Latin letters kept as it is")
B.a.j(B.a.gD(s).c,j)}c=A.d([],t.J)
for(b=A.Z(s,0,t.aA),r=J.x(b.a),m=b.b,b=new A.y(r,m,A.j(b).h("y<1>")),l=d+".";b.k();){k=b.c
k=k>=0?new A.m(m+k,r.gn()):A.l(A.E())
i=k.a
h=k.b
g=h.a
f=h.b
if(i>0){k=i-1
if(!(k<s.length))return A.a(s,k)
k=s[k]
k=k.a!==g&&k.b===f&&f!=="1"}else k=!1
e=l+g
k=k?e+".0":e+"."+f
c.push(new A.m(k,J.mE(h.c," ")))}return c},
FR(a,b){var s,r,q,p,o,n,m,l,k,j,i,h,g=A.w(t.N,t.S),f=t.t,e=A.d([],f)
for(s=a.length,r=0;r<a.length;a.length===s||(0,A.o)(a),++r){q=a[r]
p=g.i(0,q)
if(p==null){p=g.a
g.m(0,q,p)}e.push(p)}f=A.d([],f)
for(s=b.length,r=0;r<b.length;b.length===s||(0,A.o)(b),++r){q=b[r]
p=g.i(0,q)
if(p==null){p=g.a
g.m(0,q,p)}f.push(p)}o=A.af(a.length,null,!1,t.lo)
n=new A.u5(e,f)
m=0
l=0
A:for(;;){s=e.length
if(!(m<s&&l<f.length))break
B:C:{if(!(m>=0&&m<s))return A.a(e,m)
s=e[m]
if(!(l>=0&&l<f.length))return A.a(f,l)
if(s===f[l]){k=m+1
j=l+1
B.a.m(o,m,l)
l=j
m=k
break C}for(i=1;i<=400;++i)for(s=l+i,h=0;h<=i;++h){k=m+h
if(!n.$2(k,s-h))continue
j=l+(i-h)
l=j
m=k
break C}++m;++l}}return o},
wg:function wg(a){this.a=a},
wd:function wd(a){this.a=a},
we:function we(a,b){this.a=a
this.b=b},
wf:function wf(a,b){this.a=a
this.b=b},
wc:function wc(){},
uz:function uz(){},
uU:function uU(a){this.a=a},
w9:function w9(a){this.a=a},
wa:function wa(a){this.a=a},
wb:function wb(){},
uJ:function uJ(){},
u5:function u5(a,b){this.a=a
this.b=b},
cJ(a,b,c,d){return new A.bL(d,b,c)},
z6(a,b){return new A.bL(!1,b,null)},
j2(a,b){return A.FS(a,b)},
FS(a,b){var s=0,r=A.a5(t.a),q,p,o,n,m,l
var $async$j2=A.a0(function(c,d){if(c===1)return A.a2(d,r)
for(;;)switch(s){case 0:p={}
o=A.d(a.slice(0),A.J(a))
n=A.af(o.length,"",!1,t.N)
m=p.a=0
l=A.d([],t.xa)
for(;m<8;++m)l.push(new A.u6(p,o,n,b).$0())
s=3
return A.C(A.zd(l,t.P),$async$j2)
case 3:q=n
s=1
break
case 1:return A.a3(q,r)}})
return A.a4($async$j2,r)},
mv(a,b,c,d,e,f){return new A.bL(!1,new A.us(a,b,c,e,f),new A.ut(f))},
AP(a,b,c,d){return new A.bL(!1,new A.uD(a,c,d,b),new A.uE(b))},
cE(a,b,c,d,e,f,g){return new A.bL(!0,new A.ug(a,c,d,e,b,f),new A.uh(b,g))},
B5(a,b,c,d,e,f){return new A.bL(!1,new A.uS(b,c,d,e),new A.uT(f))},
c6(a,b,c,d,e){return new A.bL(!1,new A.v0(b,e,d,c),null)},
Bb(a,b,c,d,e,f,g,h){return new A.bL(!1,new A.uZ(b,c,d,e,f),new A.v_(g,h))},
H5(a){return t.f.a(B.k.ak(A.n(a),null))},
mt(a,b,c,d){var s=0,r=A.a5(t.U),q,p,o,n,m,l,k
var $async$mt=A.a0(function(e,f){if(e===1)return A.a2(f,r)
for(;;)switch(s){case 0:m=A.cr(A.ca(a))
l=A.d([],t.pW)
for(p=d.length,o="BibleAquifer/"+c+"/main/eng/json/",n=0;n<d.length;d.length===p||(0,A.o)(d),++n)l.push(A.aP("https://raw.githubusercontent.com/"+(o+d[n]+".content.json")))
k=J
s=3
return A.C(A.j2(l,b),$async$mt)
case 3:l=k.x(f),p=t.W
case 4:if(!l.k()){s=5
break}A.IR(p.a(B.k.ak(l.gn(),null)),m)
s=4
break
case 5:q=m
s=1
break
case 1:return A.a3(q,r)}})
return A.a4($async$mt,r)},
it:function it(a){this.a=a},
tr:function tr(a){this.a=a},
ts:function ts(){},
bL:function bL(a,b,c){this.b=a
this.c=b
this.d=c},
u6:function u6(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
v6:function v6(){},
v7:function v7(){},
v8:function v8(){},
vj:function vj(){},
vn:function vn(){},
vo:function vo(){},
vp:function vp(){},
vq:function vq(){},
vr:function vr(){},
vs:function vs(){},
vt:function vt(){},
v9:function v9(){},
va:function va(){},
vb:function vb(){},
vc:function vc(){},
vd:function vd(){},
ve:function ve(){},
vf:function vf(){},
vg:function vg(){},
vh:function vh(){},
vi:function vi(){},
vk:function vk(){},
vl:function vl(){},
vm:function vm(){},
us:function us(a,b,c,d,e){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e},
ur:function ur(){},
ut:function ut(a){this.a=a},
uD:function uD(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
uE:function uE(a){this.a=a},
ug:function ug(a,b,c,d,e,f){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f},
uh:function uh(a,b){this.a=a
this.b=b},
uS:function uS(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
uT:function uT(a){this.a=a},
v0:function v0(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
uZ:function uZ(a,b,c,d,e){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e},
v_:function v_(a,b){this.a=a
this.b=b},
IU(a,b){var s,r,q,p,o,n,m,l,k,j,i,h=t.N,g=A.w(h,t.Fu)
for(s=b.length,r=t.S,q=0;q<b.length;b.length===s||(0,A.o)(b),++q)for(p=A.BK(b[q]),o=p.$ti,p=new A.W(p.a(),o.h("W<1>")),o=o.c;p.k();){n=p.b
if(n==null)n=o.a(n)
m=n.b
if(B.b.q(m," ")||B.b.q(n.a," "))continue
l=g.i(0,m)
if(l==null){l=A.w(h,r)
g.m(0,m,l)
m=l}else m=l
m.bW(n.a,new A.w6(),new A.w7())}k=A.ca(a)
for(s=new A.aG(g,g.$ti.h("aG<1,2>")).gu(0);s.k();){r=s.d
j=r.a
i=r.b
k.cD(j)
for(r=i.gar(),r=r.gu(r);r.k();){p=r.gn()
k.jN(p.a,A.ay(["n",""+p.b],h,h))}}return A.cr(k)},
BK(a){return new A.M(A.Jq(a),t.dp)},
Jq(a){return function(){var s=a
var r=0,q=2,p=[],o,n,m,l,k,j,i,h,g,f,e,d,c,b,a0,a1
return function $async$BK(a2,a3,a4){if(a3===1){p.push(a4)
r=q}for(;;)switch(r){case 0:o=s.split("\n"),n=o.length,m=null,l=0,k="",j="",i=0
case 3:if(!(i<n)){r=5
break}h=o[i]
g=h.split("\t")
f=g.length
if(f<5||B.b.J(h,"#")){r=4
break}e=A.t("^(\\d+)-(\\d+)$",!0,!1,!1)
if(0>=f){A.a(g,0)
r=1
break}d=g[0]
c=e.aW(d)
if(c!=null){if(1>=f){A.a(g,1)
r=1
break}m=g[1]
f=c.b
if(2>=f.length){A.a(f,2)
r=1
break}f=f[2]
f.toString
l=A.cm(f,null)
k=""
j=""
r=4
break}b=A.ep(d,null)
if(b==null){r=4
break}if(2>=f){A.a(g,2)
r=1
break}e=g[2]
d=A.t("\\(.*?\\)|[\\d_]",!0,!1,!1)
a0=A.Y(e,d,"")
r=m!=null&&b<=l?6:7
break
case 6:if(3>=f){A.a(g,3)
r=1
break}f=g[3]
if(B.hC.q(0,f)){if(j.length===0)j=a0}else if(k.length===0&&!B.bl.q(0,f))k=a0
if(b<l){r=4
break}a1=k.length===0?j:k
r=a1.length!==0?8:9
break
case 8:r=10
return a2.b=new A.fE(m,a1),1
case 10:case 9:m=null
r=4
break
case 7:if(3>=f){A.a(g,3)
r=1
break}r=!B.bl.q(0,g[3])&&a0.length!==0?11:12
break
case 11:r=13
return a2.b=new A.fE(g[1],a0),1
case 13:case 12:case 4:++i
r=3
break
case 5:case 1:return 0
case 2:return a2.c=p.at(-1),3}}}},
w6:function w6(){},
w7:function w7(){},
IX(c1,c2){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8="text",b9=A.cr(A.ca(c2)),c0=B.b.bK(c1,A.t("\\r?\\n",!0,!1,!1))
if(!B.b.q(B.a.gE(c0),"OpenITI"))throw A.e(B.cH)
s=B.a.j8(c0,new A.wh())
r=A.d([],t.s)
for(q=A.aK(c0,s+1,null,A.J(c0).c),p=q.$ti,q=new A.Q(q,q.gl(0),p.h("Q<S.E>")),p=p.h("S.E");q.k();){o=q.d
if(o==null)o=p.a(o)
if(B.b.J(o,"~~")){if(r.length===0)B.a.j(r,"# ")
B.a.sD(r,B.a.gD(r)+(" "+B.b.L(o,2)))}else if(B.b.Z(o).length!==0)B.a.j(r,o)}q=t.t
n=A.d([],q)
for(p=r.length,o=b9.a,m=o.r,l=t.N,k=o.f,j=t.F,i=t.cr,h=t.K,g=t.S,f=0,e=0,d=0;d<r.length;r.length===p||(0,A.o)(r),++d){c=r[d]
b=A.t("^### (\\|+)\\s*",!0,!1,!1).aW(c)
a=b==null
a0=!a
if(a0){a1=b.b
if(1>=a1.length)return A.a(a1,1)
a2=a1[1].length
while(n.length<a2)B.a.j(n,0)
B.a.sl(n,a2)
a3=a2-1
if(!(a3>=0&&a3<n.length))return A.a(n,a3)
B.a.m(n,a3,n[a3]+1)
a4=B.b.L(c,a1.index+a1[0].length)
a1=A.T(n,h)
a1.push("h")
a5=B.a.T(a1,".")
f=0}else{if(B.b.J(c,"### ")){a1=c.split(" ")
if(1>=a1.length)return A.a(a1,1)
b9.aK("structural tag "+a1[1]+" read as text")}a1=A.t("^#+\\s*",!0,!1,!1)
a4=A.fX(c,a1,"",0)
a5=""}a6=A.d([],i)
a1=A.t("\\bms[A-Z]?\\d+\\b",!0,!1,!1)
a1=A.Y(a4,a1,"")
a4=A.Y(a1,"%~%"," / ")
for(a1=A.t("PageV(\\d+)P(\\d+)",!0,!1,!1).am(0,a4),a1=new A.b_(a1.a,a1.b,a1.c),a7=0,a3="";a1.k();){a8=a1.d
a9=(a8==null?j.a(a8):a8).b
b0=a9.index
a3+=B.b.v(a4,a7,b0)
if(1>=a9.length)return A.a(a9,1)
b1=a9[1]
b1.toString
b1=A.cm(b1,null)
if(2>=a9.length)return A.a(a9,2)
b2=a9[2]
b2.toString
B.a.j(a6,new A.iD(a3.length,""+b1+":"+A.cm(b2,null)))
a7=b0+a9[0].length}a1=a3+B.b.L(a4,a7)
b3=a1.charCodeAt(0)==0?a1:a1
if(B.b.Z(b3).length===0){for(a=a6.length,b4=0;b4<a6.length;a6.length===a||(0,A.o)(a6),++b4){B.a.j(m,new A.aQ("page",e,e,A.ay(["n",a6[b4].b],l,l)))
a0=k.i(0,b8)
a0.toString
e=J.L(a0)}continue}if(a){a=A.T(n,g);++f
a.push(f)
a5=B.a.T(a,".")}a=k.i(0,b8)
a.toString
b5=J.L(a)
a=B.b.ed(b3)
a1=A.d([],q)
for(a3=a6.length,b4=0;b4<a6.length;a6.length===a3||(0,A.o)(a6),++b4)a1.push(a6[b4].a)
b6=A.j8(o,a5,a,B.ae,a1)
if(a0){a=k.i(0,b8)
a.toString
B.a.j(m,new A.aQ("head",b5,J.L(a),B.B))}for(b7=0;b7<a6.length;++b7){B.a.j(m,new A.aQ("page",e,e,A.ay(["n",a6[b7].b],l,l)))
if(!(b7<b6.length))return A.a(b6,b7)
e=b6[b7]}}return b9},
IV(a4,a5,a6){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3=A.cr(A.ca(a5))
for(s=a4.$ti,r=new A.Q(a4,a4.gl(0),s.h("Q<S.E>")),q=a3.a,p=q.r,o=t.N,n=t.tl,m=t.W,l=t.f,k=q.f,j=t.S,i=t.a,s=s.h("S.E"),h=0;r.k();){g=r.d
if(g==null)g=s.a(g)
f=k.i(0,"text")
f.toString
e=J.L(f)
d=A.w(j,i)
for(f=J.aq(m.a(g.i(0,"Verses")),l),c=A.j(f),f=new A.Q(f,f.gl(f),c.h("Q<z.E>")),c=c.h("z.E");f.k();){b=f.d
if(b==null)b=c.a(b)
a=A.n(b.i(0,"Position"))
if(a!=="Right"&&a!=="Left")a3.aK("verse position "+a)
J.by(d.aY(A.q(b.i(0,"CoupletIndex")),new A.w8()),B.b.Z(A.n(b.i(0,"Text"))))}f=d.$ti.h("b2<1>")
f=A.T(new A.b2(d,f),f.h("i.E"))
B.a.bu(f)
c=f.length
a0=0
for(;a0<f.length;f.length===c||(0,A.o)(f),++a0){a1=f[a0]
b=A.d([],n)
b.push(a6);++h
b.push(h)
b=B.a.T(b,".")
a2=d.i(0,a1)
a2.toString
A.j8(q,b,J.mE(a2," / "),B.ae,B.G)}B.a.j(p,new A.aQ("head",e,e,A.ay(["text",A.n(g.i(0,"Title"))],o,o)))}return a3},
wh:function wh(){},
w8:function w8(){},
IY(a2,a3){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1=A.ca(a3)
for(s=B.b.bK(a2,A.t("\\r?\\n",!0,!1,!1)),r=s.length,q=t.F,p=t.N,o=t.I,n=t.A,m=a1.r,l=a1.f,k=0;k<s.length;s.length===r||(0,A.o)(s),++k){j=s[k].split("\t")
i=j.length
if(i>=8){h=A.t("^(?:\\d+:)?[GH]\\d{4}",!0,!1,!1)
if(0>=i)return A.a(j,0)
g=j[0]
h=!h.b.test(g)}else h=!0
if(h)continue
if(1>=i)return A.a(j,1)
f=B.a.gE(j[1].split(" "))
if(3>=i)return A.a(j,3)
e=B.b.Z(j[3])
a1.cD(f)
h=l.i(0,"text")
h.toString
h=J.L(h)
g=l.i(0,"text")
g.toString
g=J.L(g)
if(4>=i)return A.a(j,4)
d=B.b.Z(j[4])
if(5>=i)return A.a(j,5)
c=B.b.Z(j[5])
if(6>=i)return A.a(j,6)
b=B.b.Z(j[6])
B.a.j(m,new A.aQ("head",h,g,A.ay(["text",e,"translit",d,"morph",c,"gloss",b],p,p)))
if(7>=i)return A.a(j,7)
i=j[7]
c=A.t("<br\\s*/?>",!1,!1,!1)
i=A.cT(A.Y(i,c,"\n"),A.t('<a [^>]*?title="([^"]*)"[^>]*>[^<]*</a>',!0,!1,!1),n.a(o.a(new A.wi())),null)
h=A.t("<[^>]*>",!0,!1,!1)
i=A.Y(i,h,"")
h=A.t("[ \\t]+",!0,!1,!1)
i=A.Y(i,h," ")
h=A.t("\\s*\\n\\s*",!0,!1,!1)
i=A.Y(i,h,"\n")
h=A.t("^_+\\s*",!0,!0,!1)
a=B.b.Z(A.Y(i,h,""))
a1.cc(e," ",A.ay(["lemma",e,"gloss",b],p,p))
for(i=A.t("(\\S+)(\\s*)",!0,!1,!1).am(0,a),i=new A.b_(i.a,i.b,i.c);i.k();){a0=i.d
h=(a0==null?q.a(a0):a0).b
g=h.length
if(1>=g)return A.a(h,1)
d=h[1]
d.toString
if(2>=g)return A.a(h,2)
h=h[2]
h.toString
a1.di(d,h)}}return A.cr(a1)},
IS(a0,a1,a2,a3){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d=null,c=A.cr(A.ca(a3)),b=t.N,a=A.w(b,b)
for(s=A.xL(A.xK(a1),"entry"),r=J.x(s.a),s=new A.bZ(r,s.b,s.$ti.h("bZ<1>"));s.k();){q=r.gn()
p=q.ej("xref")
if(p==null)o=d
else{p=p.cd("bdb",d)
o=p==null?d:p.b}if(o!=null){q=q.cd("id",d)
q=q==null?d:q.b
q.toString
a.m(0,q,o)}}n=A.w(b,t.a)
for(s=A.xL(A.xK(a2),"w"),r=J.x(s.a),s=new A.bZ(r,s.b,s.$ti.h("bZ<1>"));s.k();){q=r.gn()
o=a.i(0,A.xN(q))
p=A.t("^(\\d+)(\\w?)$",!0,!1,!1)
q=q.cd("aug",d)
q=q==null?d:q.b
m=p.aW(q==null?"":q)
if(o==null||m==null)continue
q=n.aY(o,new A.w_())
p=m.b
l=p.length
if(1>=l)return A.a(p,1)
k=p[1]
k.toString
k=B.b.bE(k,4,"0")
if(2>=l)return A.a(p,2)
J.by(q,"H"+k+A.B(p[2]))}for(s=A.xL(A.xK(a0),"entry"),r=J.x(s.a),s=new A.bZ(r,s.b,s.$ti.h("bZ<1>")),q=t.F,j=c.a;s.k();){p=r.gn()
l=p.cd("id",d)
l=l==null?d:l.b
l.toString
k=p.ej("w")
i=k==null?d:B.b.Z(A.xN(k))
if(i==null)i=""
if(i.length===0){c.aK("article without a headword left out")
continue}h=n.i(0,l)
if(h==null)h=B.t
g=new A.as("")
k=p.b$
B.a.a_(k.a,k.$ti.h("~(1)").a(new A.w0(g)))
p=p.ej("status")
if((p==null?d:A.xN(p))==="base")c.aK("article is only an outline")
p=A.eg(h,b)
if(p==null)p=l
j.cD(p)
p=j.f
l=p.i(0,"text")
l.toString
l=J.L(l)
p=p.i(0,"text")
p.toString
B.a.j(j.r,new A.aQ("head",l,J.L(p),A.ay(["text",i],b,b)))
j.jN(i,A.ay(["lemma",i,"strong",J.mE(h," ")],b,b))
for(p=A.t("(\\S+)(\\s*)",!0,!1,!1),l=g.a,l=p.am(0,B.b.Z(l.charCodeAt(0)==0?l:l)),l=new A.b_(l.a,l.b,l.c);l.k();){f=l.d
p=(f==null?q.a(f):f).b
k=p.length
if(1>=k)return A.a(p,1)
e=p[1]
e.toString
if(2>=k)return A.a(p,2)
p=p[2]
k=p
k.toString
if(B.b.q(k,"\n"))p="\n"
else{p=p
p.toString}j.di(e,p)}}return c},
IR(a2,a3){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1
for(s=J.aq(a2,t.f),r=A.j(s),s=new A.Q(s,s.gl(s),r.h("Q<z.E>")),q=t.F,p=t.I,o=t.A,n=a3.a,m=n.r,l=n.f,k=t.N,r=r.h("z.E"),j=t.s,i=t.ff,h=t.zK;s.k();){g=s.d
if(g==null)g=r.a(g)
f=A.n(g.i(0,"index_reference"))
e=A.t("^\\d{8}(?:-\\d{8})?$",!0,!1,!1)
d=e.b.test(f)?new A.ai(A.d(f.split("-"),j),i.a(new A.vY()),h).T(0,"-"):f
c=B.b.Z(A.n(g.i(0,"title")))
n.cD(d)
e=l.i(0,"text")
e.toString
e=J.L(e)
b=l.i(0,"text")
b.toString
B.a.j(m,new A.aQ("head",e,J.L(b),A.ay(["text",c],k,k)))
n.cc(c,"\n",A.ay(["lemma",c],k,k))
g=A.n(g.i(0,"content"))
b=A.t("\\s+",!0,!1,!1)
g=A.Y(g,b," ")
e=A.t("</(?:p|h\\d|li|tr)>|<br\\s*/?>",!0,!1,!1)
g=A.Y(g,e,"\n")
e=A.t("<[^>]*>",!0,!1,!1)
a=A.cT(A.Y(g,e,""),A.t("&(#?\\w+);",!0,!1,!1),o.a(p.a(new A.vZ(a3))),null)
for(g=A.t("(\\S+)(\\s*)",!0,!1,!1).am(0,a),g=new A.b_(g.a,g.b,g.c);g.k();){a0=g.d
e=(a0==null?q.a(a0):a0).b
b=e.length
if(1>=b)return A.a(e,1)
a1=e[1]
a1.toString
if(2>=b)return A.a(e,2)
e=e[2]
b=e
b.toString
if(B.b.q(b,"\n"))e="\n"
else{e=e
e.toString}n.di(a1,e)}}},
wi:function wi(){},
w_:function w_(){},
w0:function w0(a){this.a=a},
vY:function vY(){},
vZ:function vZ(a){this.a=a},
cr(a){return new A.f6(a,A.w(t.N,t.S))},
f6:function f6(a,b){this.a=a
this.b=b},
nD:function nD(){},
nE:function nE(){},
j8(a,a0,a1,a2,a3){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b=A.d([],t.o)
for(s=$.eS().am(0,a1),s=new A.b_(s.a,s.b,s.c),r=t.F,q=0;s.k();){p=s.d
o=(p==null?r.a(p):p).b
n=o.index
for(;;){m=a2.length
l=q<m
if(l){if(!(q>=0))return A.a(a2,q)
k=a2[q].a<=n}else k=!1
if(!k)break
j=q+1
if(!(q>=0&&q<m))return A.a(a2,q)
B.a.j(b,a2[q])
q=j}if(l){if(!(q>=0))return A.a(a2,q)
m=a2[q].c<n+o[0].length}else m=!1
if(m){i=n
for(;;){m=a2.length
if(q<m){if(!(q>=0))return A.a(a2,q)
l=a2[q].c<n+o[0].length}else l=!1
if(!l)break
if(!(q>=0&&q<m))return A.a(a2,q)
m=a2[q].c
if(i<m)B.a.j(b,new A.cD(m,B.B,i))
if(!(q<a2.length))return A.a(a2,q)
m=a2[q]
i=m.a
if(i>n+o[0].length)break;++q
B.a.j(b,m)}o=n+o[0].length
if(i<o)B.a.j(b,new A.cD(o,B.B,i))}else B.a.j(b,new A.cD(n+o[0].length,B.B,n))}B.a.F(b,A.aK(a2,q,null,A.J(a2).c))
s=a.f.i(0,"text")
s.toString
h=J.L(s)
a.fs(a0,b.length===0?a1:B.b.v(a1,0,B.a.gE(b).c))
for(g=a1.length,f=0;s=b.length,f<s;f=e){e=f+1
d=e<s?b[e].c:g
s=b[f]
r=s.a
a.cc(B.b.v(a1,s.c,r),B.b.v(a1,r,d),s.b)}s=A.d([],t.t)
for(r=a3.length,o=t.E7,m=t.BP,c=0;c<a3.length;a3.length===r||(0,A.o)(a3),++c)s.push(h+new A.a6(b,o.a(new A.v2(a3[c])),m).gl(0))
return s},
v2:function v2(a){this.a=a},
IT(a1,a2){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c={},b=A.cr(A.ca(a2)),a=A.J(a1),a0=new J.b0(a1,a1.length,a.h("b0<1>"))
if(!a0.k())throw A.e(B.az)
s=a0.d
if(s==null)s=a.c.a(s)
r=t.zK
q=A.T(new A.ai(A.d(A.Y(s,"\ufeff","").split("\t"),t.s),t.ff.a(new A.w1()),r),r.h("S.E"))
p=new A.w2(q)
o=p.$1("Heb Sort")
n=p.$1("Greek Sort")
m=p.$1("Language")
l=p.$1("VerseId")
k=p.$1("Hdg")
j=m+1
s=A.d([],t.t)
for(r=["begQ","BSB version","pnc","endQ"],i=r.length,h=0;h<i;++h)s.push(p.$1(r[h]))
g=p.$1("footnotes")
f=p.$1("End text")
c.a=""
c.b=A.d([],t.tZ)
e=new A.w3(c,m,n,o,j,s,b,f,g,k)
for(a=a.c;a0.k();){r=a0.d
i=r==null
if(J.L(i?a.a(r):r)===0)continue
d=J.yY(i?a.a(r):r,"\t")
r=d.length
i=q.length
if(r!==i){b.aK("row with "+r+" instead of "+i+" cells")
continue}if(l>>>0!==l||l>=r)return A.a(d,l)
if(d[l].length!==0){e.$0()
if(l>>>0!==l||l>=d.length)return A.a(d,l)
r=d[l]
c.a=A.Jh(A.fX(r,"Song of Solomon","Song",0),"bible")}r=d.length
if(!(j>=0&&j<r))return A.a(d,j)
if(d[j].length===0){if(1>=s.length)return A.a(s,1)
i=s[1]
if(!(i>=0&&i<r))return A.a(d,i)
i=B.b.Z(d[i]).length!==0
r=i}else r=!0
if(r)B.a.j(c.b,d)}e.$0()
return b},
FY(c0,c1,c2,c3,c4,c5,c6){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4="<span class=.reftext.>.*?</span>",b5="<[^>]*>",b6=" ",b7=new A.as(""),b8=A.d([],t.o),b9=A.d([],t.wt)
for(s=J.ae(c2),r=s.gu(c2),q=t.N,p=t.F,o=t.s,n=!0;r.k();){m=r.gn()
l=c4.$1(m)
k=A.d([],o)
for(j=c3.length,i=J.X(m),h=0;h<c3.length;c3.length===j||(0,A.o)(c3),++h){g=i.i(m,c3[h])
f=A.t(b4,!0,!1,!1)
g=A.Y(g,f,"")
f=A.t(b5,!0,!1,!1)
g=A.Y(g,f,b6)
f=A.t("\\s+",!0,!1,!1)
k.push(B.b.Z(A.Y(g,f,b6)))}for(k=A.Z(k,0,q),j=J.x(k.a),g=k.b,k=new A.y(j,g,A.j(k).h("y<1>")),e=!1;k.k();){f=k.c
f=f>=0?new A.m(g+f,j.gn()):A.l(A.E())
d=f.a
c=f.b
if(c.length!==0)if(d===1){f=A.t("^[-.\\s]+$",!0,!1,!1)
f=f.b.test(c)}else f=!1
else f=!0
if(f)continue
f=A.t("^[\u201c\u2018([]+$",!0,!1,!1)
b=f.b.test(c)
a=d>1&&!B.b.J(c,"\u2014")&&!b
if(!n&&!a)b7.a+=" "
for(f=A.t("[\\[\\]{}]|[^\\[\\]{}]+",!0,!1,!1).am(0,c),f=new A.b_(f.a,f.b,f.c),a0=d!==1;f.k();){a1=f.d
a2=(a1==null?p.a(a1):a1).b
if(0>=a2.length)return A.a(a2,0)
a2=a2[0]
a2.toString
if(a2==="["||a2==="{")e=!0
else if(a2==="]"||a2==="}")e=!1
else{a3=b7.a
a4=a3.length
b7.a=a3+a2
if(a0)continue
for(a2=$.eS().am(0,a2),a2=new A.b_(a2.a,a2.b,a2.c);a2.k();){a5=a2.d
a3=(a5==null?p.a(a5):a5).b
a6=a3.index
a3=a3[0].length
a7=A.k4(null,null,q,q)
a7.F(0,l)
if(e)a7.m(0,"supplied","yes")
B.a.j(b8,new A.cD(a4+(a6+a3),a7,a4+a6))}}}n=b}m=i.i(m,c6)
k=A.t(b4,!0,!1,!1)
m=A.Y(m,k,"")
k=A.t(b5,!0,!1,!1)
a8=B.b.Z(A.Y(m,k,b6))
if(a8.length!==0){m=b8.length
k=A.t("\\s+",!0,!1,!1)
B.a.j(b9,new A.m(m,A.Y(a8,k,b6)))}}r=b7.a
a9=B.b.ed(r.charCodeAt(0)==0?r:r)
if(b8.length===0)return
b0=c0.a
r=b0.f.i(0,"text")
r.toString
b1=J.L(r)
A.j8(b0,c1,a9,b8,B.G)
for(s=s.gu(c2),r=b0.r;s.k();){p=J.al(s.gn(),c5)
o=A.t(b4,!0,!1,!1)
p=A.Y(p,o,"")
o=A.t(b5,!0,!1,!1)
p=A.Y(p,o,b6)
o=A.t("\\s+",!0,!1,!1)
b2=B.b.Z(A.Y(p,o,b6))
if(b2.length!==0)B.a.j(r,new A.aQ("head",b1,b1,A.ay(["text",b2],q,q)))}for(s=b9.length,h=0;h<b9.length;b9.length===s||(0,A.o)(b9),++h){p=b9[h]
b3=p.a
a4=b1+(b3===0?0:b3-1)
B.a.j(r,new A.aQ("note",a4,a4+1,A.ay(["text",p.b],q,q)))}},
yq(a1,a2){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d="text",c=A.cr(A.ca(a2)),b=B.k.ak(a1,null),a=t.j,a0=a.b(b)?b:a.a(t.f.a(b).i(0,"chapters"))
for(s=t.f,r=J.aq(a0,s),q=A.j(r),r=new A.Q(r,r.gl(r),q.h("Q<z.E>")),p=c.a,o=p.r,n=p.f,m=t.N,q=q.h("z.E");r.k();){l=r.d
if(l==null)l=q.a(l)
for(k=J.aq(a.a(l.i(0,"verses")),s),j=A.j(k),k=new A.Q(k,k.gl(k),j.h("Q<z.E>")),j=j.h("z.E");k.k();){i=k.d
if(i==null)i=j.a(i)
h=i.i(0,d)
g=A.n(h==null?i.i(0,"translation"):h)
A.j8(p,A.B(l.i(0,"id"))+"."+A.B(i.i(0,"id")),B.b.Z(g),B.ae,B.G)
f=i.i(0,"footnotes")
if(typeof f=="string"){i=B.b.Z(f).length!==0
e=f}else{e=null
i=!1}if(i){i=n.i(0,d)
i.toString
i=J.L(i)
h=n.i(0,d)
h.toString
B.a.j(o,new A.aQ("note",i,J.L(h),A.ay(["text",J.Dj(e)],m,m)))}}}return c},
w1:function w1(){},
w2:function w2(a){this.a=a},
w3:function w3(a,b,c,d,e,f,g,h,i,j){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f
_.r=g
_.w=h
_.x=i
_.y=j},
w4:function w4(a){this.a=a},
w5:function w5(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
IZ(c4,c5,c6){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5=null,b6="text",b7="DomainCode",b8=A.cr(A.ca(c6)),b9=b8.a,c0=t.N,c1=A.w(c0,c0),c2=A.AQ(B.k.ak(B.b.J(c5,"\ufeff")?B.b.L(c5,1):c5,b5)),c3=A.j(c2)
c2=new A.Q(c2,c2.gl(c2),c3.h("Q<z.E>"))
s=t.f
r=t.jS
c3=c3.h("z.E")
while(c2.k()){q=c2.d
if(q==null)q=c3.a(q)
p=A.n(q.i(0,"Code"))
q=r.a(q.i(0,"SemanticDomainLocalizations"))
q=A.eg(J.aq(q==null?B.u:q,s),s)
q=A.b6(q==null?b5:q.i(0,"Label"))
c1.m(0,p,q==null?"":q)}o=new A.wn(c1)
n=new A.wo(b9)
m=new A.wm(b9,n)
c1=A.AQ(B.k.ak(B.b.J(c4,"\ufeff")?B.b.L(c4,1):c4,b5))
c2=A.j(c1)
c1=new A.Q(c1,c1.gl(c1),c2.h("Q<z.E>"))
c3=b9.f
q=b9.r
p=t.s
l=t.Ag
k=t.vY
j=t.t
c2=c2.h("z.E")
while(c1.k()){i=c1.d
if(i==null)i=c2.a(i)
h=B.b.Z(A.n(i.i(0,"Lemma")))
g=A.d([],p)
f=r.a(i.i(0,"StrongCodes"))
f=J.x(f==null?B.u:f)
while(f.k())g.push(A.n(f.gn()))
f=A.eg(g,c0)
b9.cD(f==null?"N"+A.B(i.i(0,"MainId")):f)
f=c3.i(0,b6)
f.toString
f=J.L(f)
e=c3.i(0,b6)
e.toString
B.a.j(q,new A.aQ("head",f,J.L(e),A.ay(["text",h],c0,c0)))
b9.cc(h,"",A.ay(["lemma",h,"strong",B.a.T(g," ")],c0,c0))
g=r.a(i.i(0,"BaseForms"))
g=J.aq(g==null?B.u:g,s)
f=A.j(g)
g=new A.Q(g,g.gl(g),f.h("Q<z.E>"))
f=f.h("z.E")
while(g.k()){e=g.d
if(e==null)e=f.a(e)
d=r.a(e.i(0,"PartsOfSpeech"))
c=J.mE(d==null?B.u:d,", ")
if(c.length!==0)m.$1(c)
e=r.a(e.i(0,"LEXMeanings"))
e=J.aq(e==null?B.u:e,s)
d=A.j(e)
e=new A.Q(e,e.gl(e),d.h("Q<z.E>"))
d=d.h("z.E")
b=0
while(e.k()){a=e.d
if(a==null)a=d.a(a);++b
a0=r.a(a.i(0,"LEXSenses"))
a0=A.eg(J.aq(a0==null?B.u:a0,s),s)
a1=a0==null
a2=r.a(a1?b5:a0.i(0,"Glosses"))
if(a2==null)a2=B.u
a3=A.uF(J.Dk(a2,new A.wj()).T(0,", "))
a2=A.b6(a1?b5:a0.i(0,"DefinitionShort"))
a4=A.uF(a2==null?"":a2)
a2=A.aR(c0)
a5=r.a(a.i(0,"LEXSubDomains"))
a5=J.aq(a5==null?B.u:a5,s)
a6=A.j(a5)
a5=new A.Q(a5,a5.gl(a5),a6.h("Q<z.E>"))
a6=a6.h("z.E")
while(a5.k()){a7=a5.d
a2.j(0,A.n((a7==null?a6.a(a7):a7).i(0,b7)))}a5=r.a(a.i(0,"LEXDomains"))
a5=J.aq(a5==null?B.u:a5,s)
a6=A.j(a5)
a5=new A.Q(a5,a5.gl(a5),a6.h("Q<z.E>"))
a6=a6.h("z.E")
while(a5.k()){a7=a5.d
a8=A.n((a7==null?a6.a(a7):a7).i(0,b7))
if(!a2.aN(0,new A.wk(a8)))a2.j(0,a8)}a5=A.aR(c0)
for(a6=a2.$ti,a7=new A.c1(a2,a2.r,a6.h("c1<1>")),a7.c=a2.e,a6=a6.c;a7.k();){a2=a7.d
a9=o.$1(a2==null?a6.a(a2):a2)
a2=a9.length
if(a2!==0)a5.j(0,a9)}b0=a5.T(0,"; ")
a2=b0.length===0
if(a2)b8.aK("meaning without a domain")
a5=A.d([],j)
a6=r.a(a.i(0,"LEXReferences"))
a6=J.x(a6==null?B.u:a6)
while(a6.k()){a7=A.AW(A.n(a6.gn()))
if(a7!=null)a5.push(a7)}B.a.bu(a5)
a6=c3.i(0,"after")
a6.toString
a7=J.ae(a6)
a7.sD(a6,J.mD(a7.gD(a6),"\n"))
a6=c3.i(0,b6)
a6.toString
b1=J.L(a6)
a6=new A.a6(A.d([a3,a4],p),l.a(new A.wl()),k).T(0,": ")
if(a2)a=""
else{a7=A.d([],p)
a=A.b6(a.i(0,"LEXEntryCode"))
if(a!=null)a7.push(a)
a7.push(b0)
a=" ["+B.a.T(a7," ")+"]"}n.$1(""+b+". "+a6+a)
a=c3.i(0,b6)
a.toString
a=J.L(a)
a6=A.w(c0,c0)
a6.m(0,"gloss",a3)
if(!a2)a6.m(0,"domain",b0)
if(a5.length!==0)a6.m(0,"places",A.Ev(a5))
B.a.j(q,new A.aQ("sense",b1,a,a6))
b2=a1?b5:a0.i(0,"Comments")
if(typeof b2=="string"){a=B.b.Z(b2).length!==0
b3=b2}else{b3=b5
a=!1}if(a)m.$1(A.uF(b3))}}i=r.a(i.i(0,"Notes"))
i=J.aq(i==null?B.u:i,s)
g=A.j(i)
i=new A.Q(i,i.gl(i),g.h("Q<z.E>"))
g=g.h("z.E")
while(i.k()){f=i.d
f=A.b6((f==null?g.a(f):f).i(0,"Content"))
b4=A.uF(f==null?"":f)
if(b4.length!==0)m.$1("Note: "+b4)}i=c3.i(0,"after")
i.toString
g=J.ae(i)
g.sD(i,J.mD(g.gD(i),"\n"))}return b8},
AQ(a){var s
t.jS.a(a)
s=a==null?B.u:a
return J.aq(s,t.f)},
AW(a){var s,r,q,p=A.t("^\\d{14}",!0,!1,!1)
if(!p.b.test(a))return null
p=new A.uI(a)
s=p.$2(0,3)
if(typeof s!=="number")return s.aB()
r=p.$2(3,6)
if(typeof r!=="number")return r.aB()
q=p.$2(6,9)
if(typeof q!=="number")return A.ab(q)
p=p.$2(11,14)
if(typeof p!=="number")return p.aG()
return(s*1e6+r*1000+q)*1000+B.m.I(p,2)},
uF(a){var s,r=A.cT(a,A.t("\\{(\\w):([^{}]*)\\}",!0,!1,!1),t.A.a(t.I.a(new A.uG())),null)
r=A.Y(r,"|","\n")
s=A.t("[ \\t]+",!0,!1,!1)
return B.b.Z(A.Y(r,s," "))},
wn:function wn(a){this.a=a},
wo:function wo(a){this.a=a},
wm:function wm(a,b){this.a=a
this.b=b},
wj:function wj(){},
wk:function wk(a){this.a=a},
wl:function wl(){},
uI:function uI(a){this.a=a},
uG:function uG(){},
J_(a,b,c){var s,r=A.cr(A.ca(b)),q=t.wt,p=new A.tT(r,c,new A.as(""),A.d([],t.o),A.d([],q),A.d([],q))
for(q=J.x(a);q.k();){s=q.gn()
p.au(A.fX(s,"\ufeff","",0))}return r},
tT:function tT(a,b,c,d,e,f){var _=this
_.a=a
_.b=b
_.c=null
_.d=c
_.e=d
_.f=e
_.r=f},
tU:function tU(a,b,c){this.a=a
this.b=b
this.c=c},
J5(a){return B.a.aN(a.Q,new A.wt())},
IA(a,b,c){var s,r,q,p
switch(B.a.gE(a.split("-"))){case"grc":s="\u03b2\u03b3\u03b4\u03b6\u03b8\u03ba\u03bb\u03bc\u03c0\u03c1\u03c3\u03c4\u03c6\u03c7"
break
case"fr":s="cdjlmnstu"
break
default:s=""
break}r=b.length
q=!0
if(r!==0){p=c.length
if(p!==0){if(0>=p)return A.a(c,0)
q=!B.b.q("'\u2019\u1fbd\u02bc",c[0])}}if(q)return""
q=r-1
if(!(q>=0))return A.a(b,q)
if(B.b.q(s,b[q].toLowerCase())){if(0>=c.length)return A.a(c,0)
s=c[0]}else s=""
return s},
Hj(a){var s,r,q,p
if(A.bv(A.aK(a,0,A.bQ(4,"count",t.S),A.aA(a).h("z.E")),0,null)==="GGUF")return new A.uN(A.DF(A.nh(a)))
s=A.Ey(a)
r=A.t("^grc_(proiel|perseus)_",!0,!1,!1)
q=s.io("lang")
p=s.io("name")
return new A.uO(r.b.test(q+"_"+p),A.t("^(.+)['\u2019\u1fbd]$",!0,!1,!1),s)},
AY(a,b,c){return new A.M(A.Hg(a,b,c),t.A4)},
Hg(a,b,c){return function(){var s=a,r=b,q=c
var p=0,o=2,n=[],m,l,k,j,i,h,g,f,e,d,a0,a1,a2,a3,a4,a5,a6
return function $async$AY(a7,a8,a9){if(a8===1){n.push(a9)
p=o}for(;;)A:switch(p){case 0:a5=A.t("[.?!\u05c3]$",!0,!1,!1)
a6=A.d([],t.B0)
m=t.xP,l=a5.b,k=0,j=1
case 3:if(!(k<r.length)){p=5
break}for(;;){h=r.length
g=!1
if(j<h){if(!(j>=0&&j<q.length)){A.a(q,j)
p=1
break A}if(q[j]!==!0){g=j-1
if(!(g>=0)){A.a(r,g)
p=1
break A}g=r[g]
h=!l.test(g)}else h=g}else h=g
if(!h)break;++j}h=s.bq(B.a.a8(r,k,j)),g=h.$ti,h=new A.W(h.a(),g.h("W<1>")),g=g.c
case 6:if(!h.k()){p=7
break}f=h.b
if(f==null)f=g.a(f)
p=8
return a7.b=null,1
case 8:f=A.Z(f==null?B.e2:f,0,m)
e=J.x(f.a)
d=f.b
f=new A.y(e,d,A.j(f).h("y<1>"))
while(f.k()){a0=f.c
a0=a0>=0?new A.m(d+a0,e.gn()):A.l(A.E())
a1=a0.a
a2=a0.b
a0=k+a1
if(!(a0>=0&&a0<r.length)){A.a(r,a0)
p=1
break A}a0=a2.gpq()
a3=a2.r
a4=a3<0
if(a4)a3=a1
a4=a4?"root":a2.w
B.a.j(a6,new A.bF(a2.a,a2.b,a0,k+a3,a4))}p=6
break
case 7:case 4:i=j+1,k=j,j=i
p=3
break
case 5:p=9
return a7.b=a6,1
case 9:case 1:return 0
case 2:return a7.c=n.at(-1),3}}}},
Ja(a){var s,r,q,p,o,n,m,l,k=new A.wv(a)
for(s=a.length,r=0,q="";r<s;++r,q=m){p=a[r]
o=r===1&&B.b.q("iI",a[0])
n=!1
if(B.b.q("uU",p))if(k.$1(r+1)){if(!o)if(r!==0){m=r-1
if(!k.$1(m)){if(!(m>=0))return A.a(a,m)
if(B.b.q("rl",a[m]))if(k.$1(r-2)){m=A.t("[aeiu]luo$",!0,!1,!1)
l=B.b.v(a,0,r+2)
m=!m.b.test(l)}else m=n
else m=n}else m=!0}else m=!0
else m=n
n=m}if(!n)m=p
else m=p==="u"?"v":"V"
m=q+m}return q.charCodeAt(0)==0?q:q},
wt:function wt(){},
hW:function hW(a,b){this.a=a
this.b=b
this.c=$},
pS:function pS(a){this.a=a},
pW:function pW(a){this.a=a},
pX:function pX(a){this.a=a},
pT:function pT(a){this.a=a},
pV:function pV(a){this.a=a},
pU:function pU(){},
uN:function uN(a){this.a=a},
uO:function uO(a,b,c){this.a=a
this.b=b
this.c=c},
uM:function uM(){},
wv:function wv(a){this.a=a},
mx(a,b,c){return A.Iy(a,b,c)},
Iy(a2,a3,a4){var s=0,r=A.a5(t.n6),q,p=2,o=[],n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1
var $async$mx=A.a0(function(a5,a6){if(a5===1){o.push(a6)
s=p}for(;;)switch(s){case 0:e={}
d=A.w(t.N,t.E2)
c=e.a=0
b=new A.vT(e,a3,a4)
a=null
p=4
k=a2.d
n=k==null?A.aP("https://crispstrobe.github.io/CrispFolio/packs/"+a2.c.$0().a+".folio.gz"):null
m=null
s=n!=null?7:8
break
case 7:m=n
a1=new A.jI()
s=9
return A.C(b.$1(m),$async$mx)
case 9:k=a1.d0(a6)
q=new A.fD(k,B.eG)
s=1
break
case 8:j=t.gv.a(new A.vS(b,d))
k.toString
s=10
return A.C(k.$2(a2.c.$0(),new A.it(j)),$async$mx)
case 10:a=a6
p=2
s=6
break
case 4:p=3
a0=o.pop()
k=A.au(a0)
if(k instanceof A.dB){l=k
throw A.e(A.kM("Download failed: "+l.a))}else throw a0
s=6
break
case 3:s=2
break
case 6:k=A.d([],t.s)
j=d
h=A.j(j).h("b2<1>")
j=A.T(new A.b2(j,h),h.h("i.E"))
B.a.bu(j)
h=j.length
for(;c<j.length;j.length===h||(0,A.o)(j),++c){g=j[c]
k.push(g+" "+A.B(J.al(d,g)))}f=B.a.T(k,"\n")
a.a.a.x="sha256:"+B.at.M(B.l.M(f)).p(0)
q=new A.fD(a.a.cw(),a.b)
s=1
break
case 1:return A.a3(q,r)
case 2:return A.a2(o.at(-1),r)}})
return A.a4($async$mx,r)},
vT:function vT(a,b,c){this.a=a
this.b=b
this.c=c},
vS:function vS(a,b){this.a=a
this.b=b},
kM(a){return new A.kL(a)},
kL:function kL(a){this.a=a},
JJ(a,b){var s,r,q,p,o=A.cw(a),n=A.cw(b),m=A.Jv(o,n),l=m.b
if(B.a.bk(l,new A.x1()))throw A.e(A.O(n.a.b+" covers no place in "+o.a.b,null,null))
s="Meanings and semantic domains: "+n.a.r
r=o.a
q=r.Q
p=A.T(q,t.N)
if(!B.a.q(q,s))p.push(s)
r=A.oL(o,r.fT(p))
r.cC("sense",l)
r.cC("domain",m.a)
return r.cw()},
x1:function x1(){},
bo(a,b,c,d){return A.Iz(a,b,c,d)},
Iz(b3,b4,b5,b6){var s=0,r=A.a5(t.H),q,p=2,o=[],n=[],m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2
var $async$bo=A.a0(function(b7,b8){if(b7===1){o.push(b8)
s=p}for(;;)switch(s){case 0:a0={}
a1=new A.vR(b4)
a0.a=0
m=new A.vO(a0,b6,b3)
p=4
s=!b3.r?7:8
break
case 7:l=1
g=b3.w
f=t.yQ
e=b3.f
d=e+"."
c=g===1
case 9:b=l
if(typeof b!=="number"){q=b.cH()
s=1
break}if(!(b<=g)){s=10
break}k=c?e:d+A.B(l)
a3=m
s=11
return A.C(a1.$1(k),$async$bo)
case 11:b=a3.$2(b8,1)
b=new A.cj(b,f)
p=12
case 15:s=17
return A.C(b.k(),$async$bo)
case 17:if(!b8){s=16
break}j=b.gn()
s=18
return A.C(b5.cG(new Uint8Array(A.ak(j))),$async$bo)
case 18:s=15
break
case 16:n.push(14)
s=13
break
case 12:n=[4]
case 13:p=4
s=19
return A.C(b.b8(),$async$bo)
case 19:s=n.pop()
break
case 14:b=l
if(typeof b!=="number"){q=b.a5()
s=1
break}l=b+1
s=9
break
case 10:s=1
break
case 8:i=new A.vQ(a1,b3)
s=!(b3 instanceof A.aT)?20:21
break
case 20:a3=A
a4=B.j
s=23
return A.C(i.$1("config.json"),$async$bo)
case 23:a4=a4.a3(b8)
a5=b3.a
a6=B.j
s=24
return A.C(i.$1("tokenizer.json"),$async$bo)
case 24:a6=a6.a3(b8)
a7=m
s=25
return A.C(a1.$1(b3.f+"/model.safetensors"),$async$bo)
case 25:s=22
return A.C(a3.cQ(a4,a5,a6,a7.$2(b8,1),b5.gef()),$async$bo)
case 22:g=b8
q=g
s=1
break
case 21:a3=B.j
s=26
return A.C(i.$1("config.json"),$async$bo)
case 26:g=a3.a3(b8)
a3=B.j
s=27
return A.C(i.$1("generation_config.json"),$async$bo)
case 27:f=a3.a3(b8)
a3=B.j
s=28
return A.C(i.$1("vocab.json"),$async$bo)
case 28:d=a3.a3(b8)
a3=A
a4=g
a5=f
a6=b3.a
a7=new A.vN(b6)
s=30
return A.C(i.$1("source.spm"),$async$bo)
case 30:a8=b8
s=31
return A.C(i.$1("target.spm"),$async$bo)
case 31:a9=b8
b0=d
b1=b5
b2=m
s=33
return A.C(a1.$1(b3.f+"/model.safetensors"),$async$bo)
case 33:s=32
return A.C(b1.pl(b2.$2(b8,0.85)),$async$bo)
case 32:s=29
return A.C(a3.e1(a4,a5,a6,a7,a8,a9,b0,b8,b5.gef()),$async$bo)
case 29:p=2
s=6
break
case 4:p=3
a2=o.pop()
g=A.au(a2)
if(g instanceof A.dB){h=g
throw A.e(A.kM("Download failed: "+h.a))}else throw a2
s=6
break
case 3:s=2
break
case 6:case 1:return A.a3(q,r)
case 2:return A.a2(o.at(-1),r)}})
return A.a4($async$bo,r)},
cL:function cL(){},
aT:function aT(a,b,c,d,e){var _=this
_.a=a
_.c=b
_.f=c
_.r=d
_.w=e},
fd:function fd(a,b,c,d,e){var _=this
_.a=a
_.c=b
_.f=c
_.r=d
_.w=e},
c7:function c7(a,b,c,d,e){var _=this
_.a=a
_.c=b
_.f=c
_.r=d
_.w=e},
vR:function vR(a){this.a=a},
vO:function vO(a,b,c){this.a=a
this.b=b
this.c=c},
vP:function vP(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
vQ:function vQ(a,b){this.a=a
this.b=b},
vN:function vN(a){this.a=a},
EJ(a,b,c){var s,r,q,p=A.cw(a),o=A.cw(b),n=A.d([],t.lx)
for(s=c.length,r=0;r<c.length;c.length===s||(0,A.o)(c),++r){q=c[r]
n.push(new A.iH(A.cw(q.a),A.cw(q.b)))}return new A.qg(p,o,n)},
qg:function qg(a,b,c){var _=this
_.a=a
_.b=b
_.c=c
_.e=$},
qh:function qh(){},
qi:function qi(a){this.a=a},
xi(a){var s=new A.mT(new A.hq(),A.d([],t.eY))
s.kt(a)
return s},
cI(a,b,c){var s=a.e.i(0,b)
if(s==null)s=A.l(A.O('The model lacks "'+b+'"',null,null))
return c==null||c===s.e?s:A.zv(s,c,0,null)},
z0(a,b,c,d){return A.xv(A.cI(a,b+".weight",c),A.cI(a,b+".bias",null).aF(0),d)},
z1(a,b,c){return new A.d7(A.cI(a,b+".weight",null).aF(0),A.cI(a,b+".bias",null).aF(0),c)},
mU(a,b,c){var s,r,q,p,o,n,m,l,k,j,i
if(b===c)return a
s=a.length
r=B.c.aG(s,b)
q=r*c
p=new Float32Array(q)
o=Math.min(b,c)
for(n=0;n<r;++n)for(m=n*c,l=n*b,k=0;k<o;++k){j=m+k
i=l+k
if(!(i>=0&&i<s))return A.a(a,i)
i=a[i]
if(!(j>=0&&j<q))return A.a(p,j)
p[j]=i}return p},
mT:function mT(a,b){var _=this
_.a=$
_.b=a
_.r=_.f=_.e=_.d=_.c=$
_.w=b},
mX:function mX(a){this.a=a},
mW:function mW(a,b){this.a=a
this.b=b},
mV:function mV(a,b){this.a=a
this.b=b},
e1(d9,e0,e1,e2,e3,e4,e5,e6,e7){var s=0,r=A.a5(t.H),q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8,b9,c0,c1,c2,c3,c4,c5,c6,c7,c8,c9,d0,d1,d2,d3,d4,d5,d6,d7,d8
var $async$e1=A.a0(function(e8,e9){if(e8===1)return A.a2(e9,r)
for(;;)A:switch(s){case 0:d3=t.f
d4=t.N
d5=A.ht(d3.a(B.k.ak(d9,null)),d4,t.X)
for(p=d3.a(B.k.ak(e0,null)).gar(),p=p.gu(p);p.k();){o=p.gn()
n=o.b
if(n!=null)d5.m(0,o.a,n)}m=new A.vD(d5)
if(!J.H(d5.i(0,"model_type"),"marian"))throw A.e(B.cn)
for(p=["normalize_before","normalize_embedding","add_final_layer_norm"],o=p.length,l=0;l<o;++l){k=p[l]
if(J.H(d5.i(0,k),!0))throw A.e(A.O("Models with "+k+" are not supported",null,null))}if(J.H(d5.i(0,"share_encoder_decoder_embeddings"),!1))throw A.e(B.ci)
j=m.$1("d_model")
i=m.$1("vocab_size")
h=A.af(i,"",!1,d4)
d3.a(B.k.ak(e5,null)).a_(0,new A.vB(h))
d6=A
s=3
return A.C(e6.$2(0,8),$async$e1)
case 3:p=8+d6.aN(e9,0,null).getUint32(0,!0)
d6=d3
d7=B.k
d8=B.j
s=4
return A.C(e6.$2(8,p),$async$e1)
case 4:g=d6.a(d7.ak(d8.a3(e9),null))
f=Math.min(A.Bj(m.$1("max_position_embeddings")),1024)
e=A.d([],t.b6)
for(o=g.gar(),o=o.gu(o),n=t.j,d=t.S,c=t.t;o.k();){b=o.gn()
a=b.a
a0=b.b
if(a==="__metadata__")continue
a1=A.H0(a)
if(a1==null)continue
d3.a(a0)
if(!J.H(a0.i(0,"dtype"),"F32"))throw A.e(A.O("Unsupported numbers: "+A.B(a0.i(0,"dtype")),null,null))
a2=J.aq(n.a(a0.i(0,"shape")),d)
if(a1==="final_logits_bias"){if(a2.gl(a2)===0)A.l(A.E())
a2=A.d([a2.i(0,a2.gl(a2)-1)],c)}a3=J.aq(n.a(a0.i(0,"data_offsets")),d)
b=a3.gl(a3)===2
if(b){a4=a3.i(0,0)
a5=a3.i(0,1)}else{a4=null
a5=null}if(!b)throw A.e(A.be("Pattern matching error"))
b=J.X(a2)
if(b.gl(a2)!==1){b=b.gD(a2)
if(typeof b!=="number"){q=b.B()
s=1
break A}a6=B.m.B(b,32)!==0}else a6=!0
b=a6?0:8
if(typeof a4!=="number"){q=A.ab(a4)
s=1
break A}if(typeof a5!=="number"){q=A.ab(a5)
s=1
break A}B.a.j(e,new A.eH([p+a4,a1,a2,p+a5,b]))}d3=m.$1("encoder_layers")
if(typeof d3!=="number"){q=d3.aB()
s=1
break}p=m.$1("decoder_layers")
if(typeof p!=="number"){q=p.aB()
s=1
break}a7=d3*16+p*26+2
d3=e.length
if(d3!==a7)throw A.e(A.O("The model has "+d3+" matrices instead of "+A.B(a7),null,null))
for(d3=["enc.pos_emb","dec.pos_emb"],p=d3.length,l=0;l<p;++l)B.a.j(e,new A.eH([0,d3[l],A.d([f,j],c),0,0]))
d3=new A.ce(A.d([],t.k))
a8=new A.hg(d3)
a8.a2("general.architecture",8)
a8.b2("marian")
a8.a2("general.name",8)
a8.b2(e1)
a8.a2("marian.vocab_size",4)
a8.ag(i)
a8.a2("marian.d_model",4)
a8.ag(j)
for(p=["encoder","decoder"],o=p.length,n=t.L,l=0;l<o;++l){a9=p[l]
b="marian."+a9
b0=A.q(m.$1(a9+"_layers"));++a8.b
b1=B.l.M(b+".n_layers")
b2=b1.length
b3=B.c.B(b2,4294967296)
b4=new Uint8Array(4)
b5=J.N(B.d.gA(b4))
b5.$flags&2&&A.f(b5,11)
b5.setUint32(0,b3,!0)
d3.j(0,n.a(b4))
b3=new Uint8Array(4)
b4=J.N(B.d.gA(b3))
b4.$flags&2&&A.f(b4,11)
b4.setUint32(0,b2/4294967296|0,!0)
d3.j(0,n.a(b3))
d3.j(0,n.a(b1))
b2=new Uint8Array(4)
b3=J.N(B.d.gA(b2))
b3.$flags&2&&A.f(b3,11)
b3.setUint32(0,4,!0)
d3.j(0,n.a(b2))
b2=new Uint8Array(4)
b3=J.N(B.d.gA(b2))
b3.$flags&2&&A.f(b3,11)
b3.setUint32(0,b0,!0)
d3.j(0,n.a(b2))
b2=A.q(m.$1(a9+"_attention_heads"));++a8.b
b1=B.l.M(b+".n_heads")
b0=b1.length
b3=B.c.B(b0,4294967296)
b4=new Uint8Array(4)
b5=J.N(B.d.gA(b4))
b5.$flags&2&&A.f(b5,11)
b5.setUint32(0,b3,!0)
d3.j(0,n.a(b4))
b3=new Uint8Array(4)
b4=J.N(B.d.gA(b3))
b4.$flags&2&&A.f(b4,11)
b4.setUint32(0,b0/4294967296|0,!0)
d3.j(0,n.a(b3))
d3.j(0,n.a(b1))
b0=new Uint8Array(4)
b3=J.N(B.d.gA(b0))
b3.$flags&2&&A.f(b3,11)
b3.setUint32(0,4,!0)
d3.j(0,n.a(b0))
b0=new Uint8Array(4)
b3=J.N(B.d.gA(b0))
b3.$flags&2&&A.f(b3,11)
b3.setUint32(0,b2,!0)
d3.j(0,n.a(b0))
b0=A.q(m.$1(a9+"_ffn_dim"));++a8.b
b1=B.l.M(b+".ffn_dim")
b=b1.length
b2=B.c.B(b,4294967296)
b3=new Uint8Array(4)
b4=J.N(B.d.gA(b3))
b4.$flags&2&&A.f(b4,11)
b4.setUint32(0,b2,!0)
d3.j(0,n.a(b3))
b2=new Uint8Array(4)
b3=J.N(B.d.gA(b2))
b3.$flags&2&&A.f(b3,11)
b3.setUint32(0,b/4294967296|0,!0)
d3.j(0,n.a(b2))
d3.j(0,n.a(b1))
b=new Uint8Array(4)
b2=J.N(B.d.gA(b))
b2.$flags&2&&A.f(b2,11)
b2.setUint32(0,4,!0)
d3.j(0,n.a(b))
b=new Uint8Array(4)
b2=J.N(B.d.gA(b))
b2.$flags&2&&A.f(b2,11)
b2.setUint32(0,b0,!0)
d3.j(0,n.a(b))}a8.a2("marian.max_position_embeddings",4)
a8.ag(f)
p=J.H(d5.i(0,"scale_embedding"),!0)?1:0
a8.a2("marian.scale_embedding",4)
a8.ag(p)
a8.a2("marian.normalize_before",4)
a8.ag(0)
p=A.n(d5.i(0,"activation_function"))
a8.a2("marian.activation_function",8)
a8.b2(p)
p=A.q(m.$1("eos_token_id"))
a8.a2("marian.eos_token_id",4)
a8.ag(p)
p=A.q(m.$1("pad_token_id"))
a8.a2("marian.pad_token_id",4)
a8.ag(p)
p=B.a.aT(h,"<unk>")
a8.a2("marian.unk_token_id",4)
a8.ag(p)
p=A.q(m.$1("decoder_start_token_id"))
a8.a2("marian.decoder_start_token_id",4)
a8.ag(p)
p=a8.gq3()
a8.e8("marian.suppress_token_ids",5,A.d([m.$1("pad_token_id")],c),p,d)
o=A.dY(d5.i(0,"num_beams"))
if(o==null)o=4
a8.a2("marian.gen.num_beams",4)
a8.ag(o)
o=A.dY(d5.i(0,"max_length"))
if(o==null)o=512
a8.a2("marian.gen.max_length",4)
a8.ag(o)
d5=J.H(d5.i(0,"early_stopping"),!0)?1:0
a8.a2("marian.gen.early_stopping",4)
a8.ag(d5)
a8.a2("marian.source_lang",8)
a8.b2("")
a8.a2("marian.target_lang",8)
a8.b2("")
a8.a2("tokenizer.ggml.model",8)
a8.b2("marian")
d5=a8.gh_()
a8.e8("tokenizer.ggml.tokens",8,h,d5,d4)
for(d4=[new A.m("source",e3),new A.m("target",e4)],o=d4.length,b=t.mX,b0=a8.gp8(),b2=t.dd,b3=t.mq,b4=t.a,b5=t.ma,l=0;l<o;++l){b6=d4[l]
b7="tokenizer.marian."+b6.a+"."
b6=A.Hh(b6.b).a
b8=b4.a(b6[1])
b5.a(d5);++a8.b
b1=B.l.M(b7+"pieces")
b9=b1.length
c0=B.c.B(b9,4294967296)
c1=new Uint8Array(4)
c2=J.N(B.d.gA(c1))
c2.$flags&2&&A.f(c2,11)
c2.setUint32(0,c0,!0)
d3.j(0,n.a(c1))
c0=new Uint8Array(4)
c1=J.N(B.d.gA(c0))
c1.$flags&2&&A.f(c1,11)
c1.setUint32(0,b9/4294967296|0,!0)
d3.j(0,n.a(c0))
d3.j(0,n.a(b1))
b9=new Uint8Array(4)
c0=J.N(B.d.gA(b9))
c0.$flags&2&&A.f(c0,11)
c0.setUint32(0,9,!0)
d3.j(0,n.a(b9))
b9=new Uint8Array(4)
c0=J.N(B.d.gA(b9))
c0.$flags&2&&A.f(c0,11)
c0.setUint32(0,8,!0)
d3.j(0,n.a(b9))
b9=b8.length
c0=B.c.B(b9,4294967296)
c1=new Uint8Array(4)
c2=J.N(B.d.gA(c1))
c2.$flags&2&&A.f(c2,11)
c2.setUint32(0,c0,!0)
d3.j(0,n.a(c1))
c0=new Uint8Array(4)
c1=J.N(B.d.gA(c0))
c1.$flags&2&&A.f(c1,11)
c1.setUint32(0,b9/4294967296|0,!0)
d3.j(0,n.a(c0))
B.a.a_(b8,d5)
b8=b2.a(b6[2])
b3.a(b0);++a8.b
b1=B.l.M(b7+"scores")
c0=b1.length
b9=B.c.B(c0,4294967296)
c1=new Uint8Array(4)
c2=J.N(B.d.gA(c1))
c2.$flags&2&&A.f(c2,11)
c2.setUint32(0,b9,!0)
d3.j(0,n.a(c1))
b9=new Uint8Array(4)
c1=J.N(B.d.gA(b9))
c1.$flags&2&&A.f(c1,11)
c1.setUint32(0,c0/4294967296|0,!0)
d3.j(0,n.a(b9))
d3.j(0,n.a(b1))
b9=new Uint8Array(4)
c0=J.N(B.d.gA(b9))
c0.$flags&2&&A.f(c0,11)
c0.setUint32(0,9,!0)
d3.j(0,n.a(b9))
b9=new Uint8Array(4)
c0=J.N(B.d.gA(b9))
c0.$flags&2&&A.f(c0,11)
c0.setUint32(0,6,!0)
d3.j(0,n.a(b9))
b9=b8.length
c0=B.c.B(b9,4294967296)
c1=new Uint8Array(4)
c2=J.N(B.d.gA(c1))
c2.$flags&2&&A.f(c2,11)
c2.setUint32(0,c0,!0)
d3.j(0,n.a(c1))
c0=new Uint8Array(4)
c1=J.N(B.d.gA(c0))
c1.$flags&2&&A.f(c1,11)
c1.setUint32(0,b9/4294967296|0,!0)
d3.j(0,n.a(c0))
B.a.a_(b8,b0)
b8=n.a(b6[3])
b.a(p);++a8.b
b1=B.l.M(b7+"types")
c0=b1.length
b9=B.c.B(c0,4294967296)
c1=new Uint8Array(4)
c2=J.N(B.d.gA(c1))
c2.$flags&2&&A.f(c2,11)
c2.setUint32(0,b9,!0)
d3.j(0,n.a(c1))
b9=new Uint8Array(4)
c1=J.N(B.d.gA(b9))
c1.$flags&2&&A.f(c1,11)
c1.setUint32(0,c0/4294967296|0,!0)
d3.j(0,n.a(b9))
d3.j(0,n.a(b1))
b9=new Uint8Array(4)
c0=J.N(B.d.gA(b9))
c0.$flags&2&&A.f(c0,11)
c0.setUint32(0,9,!0)
d3.j(0,n.a(b9))
b9=new Uint8Array(4)
c0=J.N(B.d.gA(b9))
c0.$flags&2&&A.f(c0,11)
c0.setUint32(0,5,!0)
d3.j(0,n.a(b9))
b9=b8.length
c0=B.c.B(b9,4294967296)
c1=new Uint8Array(4)
c2=J.N(B.d.gA(c1))
c2.$flags&2&&A.f(c2,11)
c2.setUint32(0,c0,!0)
d3.j(0,n.a(c1))
c0=new Uint8Array(4)
c1=J.N(B.d.gA(c0))
c1.$flags&2&&A.f(c1,11)
c1.setUint32(0,b9/4294967296|0,!0)
d3.j(0,n.a(c0))
B.a.a_(b8,p)
if(!B.d.gW(b6[0])){b6=b6[0];++a8.b
b1=B.l.M(b7+"charsmap")
b8=b1.length
b9=B.c.B(b8,4294967296)
c0=new Uint8Array(4)
c1=J.N(B.d.gA(c0))
c1.$flags&2&&A.f(c1,11)
c1.setUint32(0,b9,!0)
d3.j(0,n.a(c0))
b9=new Uint8Array(4)
c0=J.N(B.d.gA(b9))
c0.$flags&2&&A.f(c0,11)
c0.setUint32(0,b8/4294967296|0,!0)
d3.j(0,n.a(b9))
d3.j(0,n.a(b1))
b8=new Uint8Array(4)
b9=J.N(B.d.gA(b8))
b9.$flags&2&&A.f(b9,11)
b9.setUint32(0,9,!0)
d3.j(0,n.a(b8))
b8=new Uint8Array(4)
b9=J.N(B.d.gA(b8))
b9.$flags&2&&A.f(b9,11)
b9.setUint32(0,0,!0)
d3.j(0,n.a(b8))
b8=b6.length
b9=B.c.B(b8,4294967296)
c0=new Uint8Array(4)
c1=J.N(B.d.gA(c0))
c1.$flags&2&&A.f(c1,11)
c1.setUint32(0,b9,!0)
d3.j(0,n.a(c0))
b9=new Uint8Array(4)
c0=J.N(B.d.gA(b9))
c0.$flags&2&&A.f(c0,11)
c0.setUint32(0,b8/4294967296|0,!0)
d3.j(0,n.a(b9))
d3.j(0,n.a(b6))}++a8.b
b1=B.l.M(b7+"normalizer")
b6=b1.length
b8=B.c.B(b6,4294967296)
b9=new Uint8Array(4)
c0=J.N(B.d.gA(b9))
c0.$flags&2&&A.f(c0,11)
c0.setUint32(0,b8,!0)
d3.j(0,n.a(b9))
b8=new Uint8Array(4)
b9=J.N(B.d.gA(b8))
b9.$flags&2&&A.f(b9,11)
b9.setUint32(0,b6/4294967296|0,!0)
d3.j(0,n.a(b8))
d3.j(0,n.a(b1))
b6=new Uint8Array(4)
b8=J.N(B.d.gA(b6))
b8.$flags&2&&A.f(b8,11)
b8.setUint32(0,8,!0)
d3.j(0,n.a(b6))
b1=B.l.M("nmt_nfkc")
b6=b1.length
b8=B.c.B(b6,4294967296)
b9=new Uint8Array(4)
c0=J.N(B.d.gA(b9))
c0.$flags&2&&A.f(c0,11)
c0.setUint32(0,b8,!0)
d3.j(0,n.a(b9))
b8=new Uint8Array(4)
b9=J.N(B.d.gA(b8))
b9.$flags&2&&A.f(b9,11)
b9.setUint32(0,b6/4294967296|0,!0)
d3.j(0,n.a(b8))
d3.j(0,n.a(b1));++a8.b
b1=B.l.M(b7+"add_dummy_prefix")
b8=b1.length
b6=B.c.B(b8,4294967296)
b9=new Uint8Array(4)
c0=J.N(B.d.gA(b9))
c0.$flags&2&&A.f(c0,11)
c0.setUint32(0,b6,!0)
d3.j(0,n.a(b9))
b6=new Uint8Array(4)
b9=J.N(B.d.gA(b6))
b9.$flags&2&&A.f(b9,11)
b9.setUint32(0,b8/4294967296|0,!0)
d3.j(0,n.a(b6))
d3.j(0,n.a(b1))
b6=new Uint8Array(4)
b8=J.N(B.d.gA(b6))
b8.$flags&2&&A.f(b8,11)
b8.setUint32(0,7,!0)
d3.j(0,n.a(b6))
d3.j(0,n.a(A.d([1],c)));++a8.b
b1=B.l.M(b7+"remove_extra_whitespaces")
b6=b1.length
b8=B.c.B(b6,4294967296)
b9=new Uint8Array(4)
c0=J.N(B.d.gA(b9))
c0.$flags&2&&A.f(c0,11)
c0.setUint32(0,b8,!0)
d3.j(0,n.a(b9))
b8=new Uint8Array(4)
b9=J.N(B.d.gA(b8))
b9.$flags&2&&A.f(b9,11)
b9.setUint32(0,b6/4294967296|0,!0)
d3.j(0,n.a(b8))
d3.j(0,n.a(b1))
b6=new Uint8Array(4)
b8=J.N(B.d.gA(b6))
b8.$flags&2&&A.f(b8,11)
b8.setUint32(0,7,!0)
d3.j(0,n.a(b6))
d3.j(0,n.a(A.d([1],c)));++a8.b
b1=B.l.M(b7+"escape_whitespaces")
b6=b1.length
b8=B.c.B(b6,4294967296)
b9=new Uint8Array(4)
c0=J.N(B.d.gA(b9))
c0.$flags&2&&A.f(c0,11)
c0.setUint32(0,b8,!0)
d3.j(0,n.a(b9))
b8=new Uint8Array(4)
b9=J.N(B.d.gA(b8))
b9.$flags&2&&A.f(b9,11)
b9.setUint32(0,b6/4294967296|0,!0)
d3.j(0,n.a(b8))
d3.j(0,n.a(b1))
b6=new Uint8Array(4)
b8=J.N(B.d.gA(b6))
b8.$flags&2&&A.f(b8,11)
b8.setUint32(0,7,!0)
d3.j(0,n.a(b6))
d3.j(0,n.a(A.d([1],c)))}d3=A.d([],t.is)
for(d4=e.length,l=0;l<e.length;e.length===d4||(0,A.o)(e),++l){d5=e[l].a
d3.push(new A.fI(d5[1],d5[2],d5[4]))}s=5
return A.C(e7.$1(a8.j6(d3)),$async$e1)
case 5:c3=B.a.ap(e,0,new A.vC(),d)
d3=e.length,c4=0,l=0
case 6:if(!(l<e.length)){s=8
break}d4=e[l].a
c5=J.L(d4[2])===1?1:J.jb(d4[2])
c6=J.fZ(d4[2])
c7=B.b.aD(d4[1],"pos_emb")
c8=0
case 9:if(!(c8<c5)){s=11
break}c9=c8+4096
a5=Math.min(c5,c9)
s=c7?12:14
break
case 12:d0=A.H8(c8,a5,c6)
s=13
break
case 14:d5=d4[0]
s=15
return A.C(e6.$2(d5+c8*c6*4,d5+a5*c6*4),$async$e1)
case 15:d5=e9
d0=B.c.B(d5.byteOffset,4)===0?A.bT(d5,0,null):A.bT(new Uint8Array(A.ak(d5)),0,null)
case 13:d1=d4[4]===8?A.Bp(d0):A.aj(d0,0,null)
s=16
return A.C(e7.$1(d1),$async$e1)
case 16:c4+=d1.length
e2.$1(c4/c3)
case 10:c8=c9
s=9
break
case 11:d2=((A.ja(d4[4],d4[2])+31&4294967264)>>>0)-A.ja(d4[4],d4[2])
s=d2>0?17:18
break
case 17:s=19
return A.C(e7.$1(new Uint8Array(d2)),$async$e1)
case 19:case 18:case 7:e.length===d3||(0,A.o)(e),++l
s=6
break
case 8:case 1:return A.a3(q,r)}})
return A.a4($async$e1,r)},
H0(a){var s,r,q,p,o,n,m
if(a==="model.shared.weight")return"shared.embed.weight"
if(a==="final_logits_bias")return a
if(a==="lm_head.weight"||B.b.q(a,".embed_"))return null
s=A.t("^model\\.(encoder|decoder)\\.layers\\.(\\d+)\\.(.+)\\.(weight|bias)$",!0,!1,!1).aW(a)
if(s==null)throw A.e(A.O('Unknown matrix "'+a+'"',null,null))
r=s.b
if(3>=r.length)return A.a(r,3)
q=r[3].split(".")
p=q.length
if(p===2){if(0>=p)return A.a(q,0)
o=q[0]==="self_attn"?"attn":"cross"
if(1>=p)return A.a(q,1)
n=o+"_"+A.B(B.eM.i(0,q[1]))}else{if(0>=p)return A.a(q,0)
n=B.eA.i(0,q[0])}p=r.length
if(1>=p)return A.a(r,1)
o=r[1]
o.toString
o=B.b.v(o,0,3)
if(2>=p)return A.a(r,2)
m=r[2]
if(4>=p)return A.a(r,4)
return o+".blk."+A.B(m)+"."+A.B(n)+"."+A.B(r[4])},
H8(a,b,c){var s,r,q,p,o,n,m=(b-a)*c,l=new Float32Array(m),k=B.c.I(c,2)
for(s=a;s<b;++s)for(r=(s-a)*c,q=0;q<c;++q){p=s/Math.pow(1e4,2*B.c.B(q,k)/c)
o=r+q
n=q<k?Math.sin(p):Math.cos(p)
if(!(o>=0&&o<m))return A.a(l,o)
l[o]=n}return l},
Hh(a){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e=A.d([],t.s),d=A.d([],t.zp),c=A.d([],t.t),b=new Uint8Array(0)
for(s=A.mu(a),r=s.$ti,s=new A.W(s.a(),r.h("W<1>")),r=r.c,q=t.p,p=t.L;s.k();){o=s.b
if(o==null)o=r.a(o)
n=o.a
m=o.b
if(n===1&&q.b(m)){for(o=A.mu(m),l=o.$ti,o=new A.W(o.a(),l.h("W<1>")),l=l.c,k="",j=0,i=1;o.k();){h=o.b
if(h==null)h=l.a(h)
g=h.a
f=h.b
if(g===1){f=p.a(q.a(f))
k=new A.dX(!1).co(f,0,null,!0)}if(g===2)j=A.bm(f)
if(g===3)i=A.q(f)}B.a.j(e,k)
B.a.j(d,j)
B.a.j(c,i)}else if(n===2&&q.b(m))for(o=A.mu(m),l=o.$ti,o=new A.W(o.a(),l.h("W<1>")),l=l.c;o.k();){h=o.b
if(h==null)h=l.a(h)
g=h.a
f=h.b
if(g===3&&!J.H(f,1))throw A.e(B.cf)}else if(n===3&&q.b(m))for(o=A.mu(m),l=o.$ti,o=new A.W(o.a(),l.h("W<1>")),l=l.c;o.k();){h=o.b
if(h==null)h=l.a(h)
g=h.a
f=h.b
if(g===2)b=q.a(f)}}return new A.iP([b,e,d,c])},
mu(a){return new A.M(A.Go(a),t.pq)},
Go(a){return function(){var s=a
var r=0,q=1,p=[],o,n,m,l,k,j,i,h
return function $async$mu(b,c,d){if(c===1){p.push(d)
r=q}for(;;)switch(r){case 0:i={}
h=A.aN(s,0,null)
i.a=0
o=new A.uq(i,s)
n=s.length
case 2:if(!(i.a<n)){r=3
break}m=o.$0()
case 4:switch(m&7){case 0:r=6
break
case 1:r=7
break
case 2:r=8
break
case 5:r=9
break
default:r=10
break}break
case 6:r=11
return b.b=new A.m(B.c.K(m,3),o.$0()),1
case 11:r=5
break
case 7:r=12
return b.b=new A.m(B.c.K(m,3),h.getFloat64((i.a+=8)-8,!0)),1
case 12:r=5
break
case 8:l=o.$0()
k=B.c.K(m,3)
j=i.a+=l
r=13
return b.b=new A.m(k,A.aj(s,j-l,j)),1
case 13:r=5
break
case 9:r=14
return b.b=new A.m(B.c.K(m,3),h.getFloat32((i.a+=4)-4,!0)),1
case 14:r=5
break
case 10:throw A.e(B.cg)
case 5:r=2
break
case 3:return 0
case 1:return b.c=p.at(-1),3}}}},
vD:function vD(a){this.a=a},
vB:function vB(a){this.a=a},
vC:function vC(){},
uq:function uq(a,b){this.a=a
this.b=b},
cQ(a,b,c,d,e){var s=null
return A.Ii(a,b,c,d,e)},
Ii(d9,e0,e1,e2,e3){var s=0,r=A.a5(t.H),q,p=2,o=[],n=[],m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8,b9,c0,c1,c2,c3,c4,c5,c6,c7,c8,c9,d0,d1,d2,d3,d4,d5,d6,d7,d8
var $async$cQ=A.a0(function(e4,e5){if(e4===1){o.push(e5)
s=p}for(;;)A:switch(s){case 0:d1=null
d2=t.f
d3=d2.a(B.k.ak(d9,null))
d4=new A.vz(d3)
d5=!0
if(J.H(d3.i(0,"model_type"),"bert"))if(J.H(d3.i(0,"hidden_act"),"gelu")){d5=d3.i(0,"position_embedding_type")
d5=!J.H(d5==null?"absolute":d5,"absolute")}if(d5)throw A.e(B.cm)
c1=d4.$1("hidden_size")
m=d4.$1("num_hidden_layers")
d5=A.d([],t.k)
c2=new A.hg(new A.ce(d5))
c2.a2("general.architecture",8)
c2.b2("bert")
c2.a2("general.name",8)
c2.b2(e0)
c2.a2("bert.embedding_length",4)
c2.ag(c1)
d5=A.q(m)
c2.a2("bert.block_count",4)
c2.ag(d5)
d5=A.q(d4.$1("num_attention_heads"))
c2.a2("bert.attention.head_count",4)
c2.ag(d5)
d5=A.q(d4.$1("intermediate_size"))
c2.a2("bert.feed_forward_length",4)
c2.ag(d5)
d5=A.y7(d3.i(0,"layer_norm_eps"))
if(d5==null)d5=1e-12
c2.a2("bert.attention.layer_norm_epsilon",6)
c2.j1(d5)
d5=A.q(d4.$1("max_position_embeddings"))
c2.a2("bert.context_length",4)
c2.ag(d5)
c2.a2("bert.pooling_type",4)
c2.ag(1)
c2.qg("bert.normalize_embeddings",!0)
l=c2
A.HP(l,d2.a(B.k.ak(e1,null)))
d5=new Uint8Array(0)
k=new A.tk(new A.cj(A.bQ(e2,"stream",t.K),t.yQ),d5)
p=3
d6=A
s=6
return A.C(J.eU(k,8),$async$cQ)
case 6:j=d6.aN(e5,0,null).getUint32(0,!0)
d6=d2
d7=B.k
d8=B.j
s=7
return A.C(J.eU(k,j),$async$cQ)
case 7:i=d6.a(d7.ak(d8.a3(e5),null))
h=A.d([],t.b6)
for(d5=i.gar(),d5=d5.gu(d5),c3=t.j,c4=t.S;d5.k();){g=d5.gn()
f=null
e=null
d=g
f=d.a
e=d.b
c=J.H(f,"__metadata__")?null:A.H1(f)
if(c==null)continue
b=d2.a(e)
if(!J.H(J.al(b,"dtype"),"F32")){g=A.O("Unsupported numbers: "+A.B(J.al(b,"dtype")),null,null)
throw A.e(g)}a=J.aq(c3.a(J.al(b,"shape")),c4)
a0=null
a1=null
a2=J.aq(c3.a(J.al(b,"data_offsets")),c4)
c5=J.L(a2)===2
if(c5){a0=J.al(a2,0)
a1=J.al(a2,1)}if(!c5){g=A.be("Pattern matching error")
throw A.e(g)}if(J.L(a)!==1){c5=a
c6=J.X(c5)
if(c6.gl(c5)===0)A.l(A.E())
c5=c6.i(c5,0)
c6=a
c7=J.X(c6)
if(c7.gl(c6)===0)A.l(A.E())
c6=c7.i(c6,c7.gl(c6)-1)
if(typeof c5!=="number"){q=c5.aB()
n=[1]
s=4
break A}if(typeof c6!=="number"){q=A.ab(c6)
n=[1]
s=4
break A}c8=c5*c6<65536}else c8=!0
a3=c8
c5=a3?0:8
J.by(h,new A.eH([a0,c,a,a1,c5]))}J.yX(h,new A.vx())
g=h
d2=A.J(g)
a4=new A.a6(g,d2.h("r(1)").a(new A.vy()),d2.h("a6<1>")).gl(0)
g=m
if(typeof g!=="number"){q=g.aB()
n=[1]
s=4
break}if(!J.H(a4,g*16)){g=A.B(a4)
a6=m
if(typeof a6!=="number"){q=a6.aB()
n=[1]
s=4
break}a6=A.O("The model has "+g+" matrices in its layers, not "+A.B(a6*16),null,null)
throw A.e(a6)}a5=new A.vA()
a6=A.d([],t.is)
for(g=h,d2=g.length,c9=0;c9<g.length;g.length===d2||(0,A.o)(g),++c9){a7=g[c9]
J.by(a6,new A.fI(a7.a[1],a5.$2(a7.a[2],a7.a[4]),a7.a[4]))}s=8
return A.C(e3.$1(l.j6(a6)),$async$cQ)
case 8:a8=J.L(h)===0?0:J.fZ(h).a[3]
g=h,a6=g.length,c9=0
case 9:if(!(c9<g.length)){s=11
break}a9=g[c9]
d2=j
if(typeof d2!=="number"){q=A.ab(d2)
n=[1]
s=4
break}s=12
return A.C(k.du(8+d2+a9.a[0]),$async$cQ)
case 12:b0=J.L(a9.a[2])===1?1:J.jb(a9.a[2])
b1=J.fZ(a9.a[2])
b2=a5.$2(a9.a[2],a9.a[4])
b3=J.fZ(b2)
d2=b1
if(typeof d2!=="number"){q=A.ab(d2)
n=[1]
s=4
break}b4=Math.max(1,B.c.aG(262144,d2))
b5=0
case 13:d2=b5
d5=b0
if(typeof d2!=="number"){q=d2.bJ()
n=[1]
s=4
break}if(typeof d5!=="number"){q=A.ab(d5)
n=[1]
s=4
break}if(!(d2<d5)){s=14
break}d2=b0
d5=b5
if(typeof d2!=="number"){q=d2.ce()
n=[1]
s=4
break}if(typeof d5!=="number"){q=A.ab(d5)
n=[1]
s=4
break}b6=Math.min(d2-d5,A.Bj(b4))
d5=b6
d2=b1
if(typeof d5!=="number"){q=d5.aB()
n=[1]
s=4
break}if(typeof d2!=="number"){q=A.ab(d2)
n=[1]
s=4
break}s=15
return A.C(J.eU(k,d5*d2*4),$async$cQ)
case 15:d2=e5
b7=B.c.B(d2.byteOffset,4)===0?A.bT(d2,0,null):A.bT(new Uint8Array(A.ak(d2)),0,null)
if(!J.H(b3,b1)){d2=b6
d5=b3
if(typeof d2!=="number"){q=d2.aB()
n=[1]
s=4
break}if(typeof d5!=="number"){q=A.ab(d5)
n=[1]
s=4
break}b8=new Float32Array(d2*d5)
b9=0
for(;;){d2=b9
d5=b6
if(typeof d2!=="number"){q=d2.bJ()
n=[1]
s=4
break A}if(typeof d5!=="number"){q=A.ab(d5)
n=[1]
s=4
break A}if(!(d2<d5))break
d2=b9
d5=b3
if(typeof d2!=="number"){q=d2.aB()
n=[1]
s=4
break A}if(typeof d5!=="number"){q=A.ab(d5)
n=[1]
s=4
break A}c3=b9
c4=b3
if(typeof c3!=="number"){q=c3.aB()
n=[1]
s=4
break A}if(typeof c4!=="number"){q=A.ab(c4)
n=[1]
s=4
break A}c5=b1
if(typeof c5!=="number"){q=A.ab(c5)
n=[1]
s=4
break A}c6=b7
c7=b9
d0=b1
if(typeof c7!=="number"){q=c7.aB()
n=[1]
s=4
break A}if(typeof d0!=="number"){q=A.ab(d0)
n=[1]
s=4
break A}J.yW(b8,d2*d5,c3*c4+c5,c6,c7*d0)
d2=b9
if(typeof d2!=="number"){q=d2.a5()
n=[1]
s=4
break A}b9=d2+1}b7=b8}s=16
return A.C(e3.$1(a9.a[4]===8?A.Bp(b7):A.aj(b7,0,null)),$async$cQ)
case 16:d2=d1
if(d2!=null){d5=a9.a[0]
c3=b5
c4=b6
if(typeof c3!=="number"){q=c3.a5()
n=[1]
s=4
break}if(typeof c4!=="number"){q=A.ab(c4)
n=[1]
s=4
break}c5=b1
if(typeof c5!=="number"){q=A.ab(c5)
n=[1]
s=4
break}c6=a8
if(typeof c6!=="number"){q=A.ab(c6)
n=[1]
s=4
break}d2.$1((d5+(c3+c4)*c5*4)/c6)}d2=b5
d5=b4
if(typeof d2!=="number"){q=d2.a5()
n=[1]
s=4
break}if(typeof d5!=="number"){q=A.ab(d5)
n=[1]
s=4
break}b5=d2+d5
s=13
break
case 14:c0=((A.ja(a9.a[4],b2)+31&4294967264)>>>0)-A.ja(a9.a[4],b2)
d2=c0
if(typeof d2!=="number"){q=d2.bd()
n=[1]
s=4
break}s=d2>0?17:18
break
case 17:s=19
return A.C(e3.$1(new Uint8Array(c0)),$async$cQ)
case 19:case 18:case 10:g.length===a6||(0,A.o)(g),++c9
s=9
break
case 11:n.push(5)
s=4
break
case 3:n=[2]
case 4:p=2
s=20
return A.C(k.a.b8(),$async$cQ)
case 20:s=n.pop()
break
case 5:case 1:return A.a3(q,r)
case 2:return A.a2(o.at(-1),r)}})
return A.a4($async$cQ,r)},
HP(a5,a6){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1="type",a2=null,a3=t.f,a4=a3.a(a6.i(0,"model"))
if(!J.H(a4.i(0,a1),"WordPiece")||!J.H(a4.i(0,"continuing_subword_prefix"),"##"))throw A.e(B.cw)
s=t.N
r=t.S
q=a3.a(a4.i(0,"vocab")).dZ(0,s,r)
p=A.af(q.gbG().bF(0,B.a3)+1,"",!1,s)
q.a_(0,new A.uV(p))
a5.a2("tokenizer.ggml.model",8)
a5.b2("bert")
a5.a2("tokenizer.ggml.type",4)
a5.ag(0)
o=a5.gh_()
a5.e8("tokenizer.ggml.tokens",8,p,o,s)
for(n=[B.fO,B.fZ,B.h_,B.h4,B.he],m=n.length,l=t.L,k=a5.a,j=0;j<m;++j){i=n[j]
h=i.b
g=q.i(0,h)
if(g==null)g=A.l(A.O("The model has no "+h,a2,a2));++a5.b
f=B.l.M("tokenizer.ggml."+i.a+"_token_id")
i=f.length
e=B.c.B(i,4294967296)
d=new Uint8Array(4)
c=J.N(B.d.gA(d))
c.$flags&2&&A.f(c,11)
c.setUint32(0,e,!0)
k.j(0,l.a(d))
e=new Uint8Array(4)
d=J.N(B.d.gA(e))
d.$flags&2&&A.f(d,11)
d.setUint32(0,i/4294967296|0,!0)
k.j(0,l.a(e))
k.j(0,l.a(f))
i=new Uint8Array(4)
e=J.N(B.d.gA(i))
e.$flags&2&&A.f(e,11)
e.setUint32(0,4,!0)
k.j(0,l.a(i))
i=new Uint8Array(4)
e=J.N(B.d.gA(i))
e.$flags&2&&A.f(e,11)
e.setUint32(0,g,!0)
k.j(0,l.a(i))}b=a3.a(a6.i(0,"normalizer"))
a=a3.a(a6.i(0,"pre_tokenizer"))
if(J.H(b.i(0,a1),"BertNormalizer")&&J.H(a.i(0,a1),"BertPreTokenizer")){if(J.H(b.i(0,"lowercase"),!0)&&!J.H(b.i(0,"strip_accents"),!1))return
throw A.e(B.cx)}n=A.d([],t.bk)
m=t.jS.a(b.i(0,"normalizers"))
m=J.x(m==null?B.u:m)
while(m.k())n.push(a3.a(m.gn()))
r=A.aK(n,0,A.bQ(3,"count",r),a3)
m=r.$ti
if(new A.ai(r,m.h("A?(S.E)").a(new A.uW()),m.h("ai<S.E,A?>")).T(0," ")!=="NFD Lowercase StripAccents"||A.aK(n,3,a2,a3).aN(0,new A.uX())||!J.H(a.i(0,a1),"Split")||!J.H(a.i(0,"behavior"),"Removed")||!J.H(a.i(0,"invert"),!0))throw A.e(B.ay)
a0=new A.uY()
r=A.n(a0.$1(a.i(0,"pattern")))
a5.a2("tokenizer.folio.split",8)
a5.b2(r)
r=t.s
m=A.d([],r)
for(a3=A.aK(n,3,a2,a3),n=a3.$ti,a3=new A.Q(a3,a3.gl(0),n.h("Q<S.E>")),n=n.h("S.E");a3.k();){l=a3.d
if(l==null)l=n.a(l)
B.a.F(m,A.d([a0.$1(l.i(0,"pattern")),A.n(l.i(0,"content"))],r))}a5.e8("tokenizer.folio.replace",8,m,o,s)},
H1(a){var s,r,q,p,o,n=B.b.J(a,"bert.")?B.b.L(a,5):a,m=B.en.i(0,n)
if(m!=null)return m
s=A.t("^encoder\\.layer\\.(\\d+)\\.(.+)\\.(weight|bias)$",!0,!1,!1).aW(n)
if(s!=null){r=s.b
if(2>=r.length)return A.a(r,2)
q=B.eo.i(0,r[2])
if(q==null)q=A.l(A.O('Unknown matrix "'+a+'"',null,null))
p=r.length
if(1>=p)return A.a(r,1)
o=r[1]
if(3>=p)return A.a(r,3)
return"blk."+A.B(o)+"."+q+"."+A.B(r[3])}r=A.t("^(syntax|prefix|morph|classifier|cls\\.predictions)\\.",!0,!1,!1)
return r.b.test(n)&&!B.b.J(n,"cls.predictions.decoder.")?n:null},
vz:function vz(a){this.a=a},
vx:function vx(){},
vy:function vy(){},
vA:function vA(){},
tk:function tk(a,b){var _=this
_.a=a
_.b=b
_.d=_.c=0},
uV:function uV(a){this.a=a},
uW:function uW(){},
uX:function uX(){},
uY:function uY(){},
nh(a){var s=t.N
s=new A.ng(a,A.aN(a,0,null),A.w(s,t.K),A.w(s,t.rn))
s.kx(a)
return s},
zv(a,b,c,d){var s,r,q=a.r
q===$&&A.k()
s=d==null?a.d:d
r=b==null?a.e:b
return new A.em(a.a,a.b,a.c+c*q,s-c,r,a.f,q)},
Ha(a){var s,r,q
for(s=Math.abs(a),r=1,q=0;q<s;++q)r*=2
return a<0?1/r:r},
JD(a){var s,r,q,p,o=B.m.ge7(a)?32768:0,n=Math.abs(a)
if(n===0)return o
if(n>=65504)return o|31743
for(s=n,r=0;s>=2;){s/=2;++r}for(;;){q=s<1
if(!(q&&r>-14))break
s*=2;--r}p=q?B.m.fC(s*1024):B.m.fC((s-1)*1024)
return(o|(q?0:r+15<<10>>>0)+p)>>>0},
ng:function ng(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=4
_.d=c
_.e=d},
ni:function ni(){},
em:function em(a,b,c,d,e,f,g){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f
_.r=g
_.w=$},
ux:function ux(){},
ja(a,b){var s=J.D8(b,1,new A.wY(),t.S)
return a===8?B.c.I(s,32)*34:s*4},
Bp(a){var s,r,q,p,o,n,m,l,k,j=a.length,i=new Uint8Array((j/32|0)*34),h=A.aN(i,0,null)
for(s=h.$flags|0,r=0,q=0;r<j;r+=32,q+=34){for(p=0,o=0;o<32;++o){n=r+o
if(!(n<j))return A.a(a,n)
p=Math.max(p,Math.abs(a[n]))}m=p/127
l=m===0?0:1/m
n=A.JD(m)
s&2&&A.f(h,10)
h.setUint16(q,n,!0)
for(n=q+2,o=0;o<32;++o){k=r+o
if(!(k<j))return A.a(a,k)
h.setInt8(n+o,B.m.fC(a[k]*l))}}return i},
hg:function hg(a){this.a=a
this.b=0},
wY:function wY(){},
DF(a){var s=A.d([],t.tt)
s=new A.nj(A.xi(a),A.xJ(a),s)
s.ky(a)
return s},
ze(a){return new A.bG(A.n(a),"X",B.B,null,-1,"dep")},
f5(a,b){var s,r,q,p,o,n,m=new Int32Array(b),l=a.length,k=B.c.aG(l,b)
for(s=0;s<b;++s){for(r=s*k,q=0,p=1;p<k;++p){o=r+p
if(!(o<l))return A.a(a,o)
o=a[o]
n=r+q
if(!(n>=0&&n<l))return A.a(a,n)
if(o>a[n])q=p}if(!(s<b))return A.a(m,s)
m[s]=q}return m},
DK(a0,a1){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a
B.H.R(B.a.gE(a0),0,a1,0)
B.H.R(B.a.gD(a0),0,a1,0)
for(s=a1-1,r=a0.length,q=1,p=1;p<s;++p){if(!(p<r))return A.a(a0,p)
o=a0[p]
o.$flags&2&&A.f(o)
n=o.length
if(!(s<n))return A.a(o,s)
o[s]=0
if(!(p<n))return A.a(o,p)
o[p]=0
o=o[0]
if(!(q>=0&&q<r))return A.a(a0,q)
n=a0[q]
if(0>=n.length)return A.a(n,0)
if(o>n[0])q=p}for(p=0;p<a1;++p){if(!(p<r))return A.a(a0,p)
o=a0[p]
n=p===q?1:0
o.$flags&2&&A.f(o)
if(0>=o.length)return A.a(o,0)
o[0]=n}m=new Int32Array(a1)
for(p=1;p<s;++p)for(l=1;l<a1;++l){if(!(p<r))return A.a(a0,p)
o=a0[p]
n=o.length
if(!(l<n))return A.a(o,l)
k=o[l]
j=m[p]
if(!(j>=0&&j<n))return A.a(o,j)
if(k>o[j])m[p]=l}i=A.aR(t.S)
for(;;){h=A.DG(m,a1)
if(h==null)return m
for(s=A.j(h),r=new A.c1(h,h.r,s.h("c1<1>")),r.c=h.e,s=s.c,g=q,f=0,e=-1;r.k();){o=r.d
d=o==null?s.a(o):o
if(i.q(0,d))continue
if(d>>>0!==d||d>=a0.length)return A.a(a0,d)
o=a0[d]
if(d>>>0!==d||d>=a1)return A.a(m,d)
n=m[d]
if(!(n>=0&&n<o.length))return A.a(o,n)
c=o[n]
for(b=-1,l=1;l<a1;++l){if(d>>>0!==d||d>=a0.length)return A.a(a0,d)
o=a0[d]
if(!(l<o.length))return A.a(o,l)
a=o[l]
if(a>c||i.q(0,l)||h.q(0,l))continue
if(b>=0){if(d>>>0!==d||d>=a0.length)return A.a(a0,d)
o=a0[d]
if(!(b>=0&&b<o.length))return A.a(o,b)
o=a>o[b]}else o=!0
if(o)b=l}if(b>=0){if(d>>>0!==d||d>=a0.length)return A.a(a0,d)
o=a0[d]
if(!(b<o.length))return A.a(o,b)
o=o[b]>f}else o=!1
if(o){if(d>>>0!==d||d>=a0.length)return A.a(a0,d)
o=a0[d]
if(!(b>=0&&b<o.length))return A.a(o,b)
f=o[b]
g=b
e=d}}if(e<0)e=h.bB(0,new A.ny(i),new A.nz(h))
if(!(e>=0&&e<a1))return A.a(m,e)
m[e]=g
i.j(0,e)}},
DG(a,b){var s,r,q,p,o,n=t.S,m=A.aR(n)
for(s=b-1,r=a.length,q=1;q<s;++q){p=A.aR(n)
o=q
for(;;){if(!(o!==0&&m.j(0,o)))break
p.j(0,o)
if(!(o>=0&&o<r))return A.a(a,o)
o=a[o]
if(p.q(0,o))return p}}return null},
DI(a,b){var s,r,q,p,o,n,m,l,k=A.aR(t.N)
for(s=A.no(a,!1),r=s.$ti,s=new A.W(s.a(),r.h("W<1>")),r=r.c,q=0,p=!1,o=!1;s.k();){n=s.b
if(n==null)n=r.a(n)
m=!1
if(p){p=m
continue}if(!k.j(0,n))break
l=$.x4().i(0,n)
l.toString
if(b.$1(l)){n=n.length
q+=n
if(o)break
p=n>1}else{if(n.length<=1)break
p=m
o=!0}}return q<a.length?q:0},
no(a,b){return new A.M(A.DJ(a,b),t.of)},
DJ(a,b){return function(){var s=a,r=b
var q=0,p=2,o=[],n,m,l,k,j,i,h,g
return function $async$no(c,d,e){if(d===1){o.push(e)
q=p}for(;;)switch(q){case 0:g={}
g.a=0,n=s.length,m=!r,l=t.N
case 3:if(!(g.a<n)){q=5
break}k=$.C2()
j=A.J(k)
i=A.eg(new A.a6(k,j.h("r(1)").a(new A.np(g,s)),j.h("a6<1>")),l)
if(i==null){q=1
break}q=6
return c.b=i,1
case 6:q=m&&i.length>1?7:8
break
case 7:if(0>=i.length){A.a(i,0)
q=1
break}q=9
return c.b=i[0],1
case 9:case 8:h=g.a+i.length
g.a=h
case 4:g={},g.a=h
q=3
break
case 5:case 1:return 0
case 2:return c.c=o.at(-1),3}}}},
DH(a,b){var s,r,q,p,o,n,m,l,k,j,i=A.aR(t.N)
for(s=a.split(""),r=s.length,q=0;q<r;++q){p=s[q]
if(!B.b.q("\u05d0\u05d4\u05d5\u05d9",p))i.j(0,p)}for(s=J.x(b),r=i.giQ(i),o=t.Ag,n=t.vY,m=t.s;s.k();){l=s.gn()
k=A.d(l.split(""),m)
j=new A.a6(k,o.a(new A.nl()),n).gl(0)
if(new A.a6(k,o.a(r),n).gl(0)>=Math.min(2,Math.min(i.a,j))){i=A.t("^(\\[.+|##.*)$",!0,!1,!1)
return i.b.test(l)?null:l}}return null},
bG:function bG(a,b,c,d,e,f){var _=this
_.a=a
_.b=b
_.c=c
_.f=d
_.r=e
_.w=f},
nj:function nj(a,b,c){var _=this
_.a=a
_.b=b
_.Q=_.z=_.y=_.x=_.w=_.r=_.f=_.e=_.d=_.c=$
_.as=null
_.ay=_.ax=_.at=$
_.ch=c},
nA:function nA(a,b){this.a=a
this.b=b},
nw:function nw(a,b,c){this.a=a
this.b=b
this.c=c},
nv:function nv(){},
nu:function nu(a,b,c,d,e,f,g,h,i,j,k,l,m,n,o,p){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f
_.r=g
_.w=h
_.x=i
_.y=j
_.z=k
_.Q=l
_.as=m
_.at=n
_.ax=o
_.ay=p},
nq:function nq(a,b,c){this.a=a
this.b=b
this.c=c},
nr:function nr(a){this.a=a},
ns:function ns(a,b){this.a=a
this.b=b},
nt:function nt(a){this.a=a},
nx:function nx(a,b,c,d,e,f){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f},
ny:function ny(a){this.a=a},
nz:function nz(a){this.a=a},
nm:function nm(){},
nn:function nn(a,b){this.a=a
this.b=b},
np:function np(a,b){this.a=a
this.b=b},
nl:function nl(){},
nk:function nk(){},
eK:function eK(a,b){this.a=a
this.b=b},
lD:function lD(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
Iw(a,b,c,d,e){var s,r,q,p,o,n,m,l,k,j=d*4,i=c*4,h=i+j,g=h+j,f=g+j
for(s=a.length,r=b.length,q=0,p=0,o=0,n=0,m=0;m<j;++m){if(!(m<s))return A.a(a,m)
l=a[m]
k=i+m
if(!(k>=0&&k<r))return A.a(b,k)
q+=l*b[k]
k=h+m
if(!(k>=0&&k<r))return A.a(b,k)
p+=l*b[k]
k=g+m
if(!(k>=0&&k<r))return A.a(b,k)
o+=l*b[k]
k=f+m
if(!(k>=0&&k<r))return A.a(b,k)
n+=l*b[k]}e.$flags&2&&A.f(e)
if(0>=4)return A.a(e,0)
e[0]=q
if(1>=4)return A.a(e,1)
e[1]=p
if(2>=4)return A.a(e,2)
e[2]=o
if(3>=4)return A.a(e,3)
e[3]=n},
yl(a,b,c,d,e){var s,r,q,p,o,n,m=e*4,l=b*4,k=d*4
for(s=a.length,r=c.length,q=0,p=0;p<m;++p){o=l+p
if(!(o>=0&&o<s))return A.a(a,o)
o=a[o]
n=k+p
if(!(n>=0&&n<r))return A.a(c,n)
q+=o*c[n]}return q},
Be(a,b,c,d,e,f){var s,r,q,p,o,n,m,l=f*4,k=b*4,j=d*4
for(s=a.length,r=c.length,q=a.$flags|0,p=0;p<l;++p){o=k+p
if(!(o>=0&&o<s))return A.a(a,o)
n=a[o]
m=j+p
if(!(m>=0&&m<r))return A.a(c,m)
m=c[m]
q&2&&A.f(a)
a[o]=n+m*e}},
h_:function h_(a,b){this.a=a
this.b=b},
kl:function kl(a,b,c){this.a=a
this.b=b
this.c=c},
hq:function hq(){this.a=$
this.b=65536},
nY:function nY(){},
nZ:function nZ(a,b){this.a=a
this.b=b},
lS:function lS(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
fK:function fK(a,b,c,d,e,f){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f},
xv(a,b,c){var s=new A.bk(a,b)
s.ep(a,b,c)
return s},
yo(a,b,c,d,e,f){var s,r,q,p,o,n=!1
if(b.d)if(c.d){n=c.a.d
n=(n+7&4294967288)>>>0===n}if(n){s=a==null?null:a.p9(b.c,c.c,d,e,f)
if(s!=null)return s}r=b.$2(e,f)
switch(d.a){case 0:for(n=r.length,q=r.$flags|0,p=0;p<n;++p)if(r[p]<0){q&2&&A.f(r)
r[p]=0}break
case 1:for(n=r.length,p=0;p<n;++p){q=r[p]
o=Math.exp(-q)
r.$flags&2&&A.f(r)
r[p]=q/(1+o)}break
case 2:A.Bt(r)
break}return c.$2(r,f)},
Jf(a,b,c,d){var s,r,q,p,o,n,m,l=a.d,k=a.e,j=B.c.I(k,4),i=d*l,h=new Float32Array(i),g=new Float32Array(k),f=new Float64Array(4)
for(k=b.length,s=0;s<l;++s){a.c9(s,g)
if(!(s<k))return A.a(b,s)
r=b[s]
for(q=0;p=q+4,p<=d;q=p){A.Iw(g,c,q*j,j,f)
for(o=0;o<4;++o){n=(q+o)*l+s
m=f[o]
if(!(n>=0&&n<i))return A.a(h,n)
h[n]=m+r}}for(;q<d;++q){n=q*l+s
m=A.yl(g,0,c,q*j,j)
if(!(n>=0&&n<i))return A.a(h,n)
h[n]=m+r}}return h},
Bt(a){var s,r,q,p,o,n,m,l,k,j
for(s=a.length,r=a.$flags|0,q=0;q<s;++q){p=a[q]
if(p>=6)continue
if(p<=-6){r&2&&A.f(a)
a[q]=0
continue}o=(p+6)*512
n=B.m.dg(o)
m=$.CC()
l=m.length
if(!(n>=0&&n<l))return A.a(m,n)
k=m[n]
j=n+1
if(!(j<l))return A.a(m,j)
j=m[j]
r&2&&A.f(a)
a[q]=k+(j-k)*(o-n)}return a},
bk:function bk(a,b){var _=this
_.a=a
_.b=b
_.c=null
_.d=!1},
d7:function d7(a,b,c){this.a=a
this.b=b
this.c=c},
uu:function uu(){},
uv:function uv(){},
DZ(a,b){var s,r,q,p=t.z2,o=A.d([],p)
p=A.d([],p)
s=t.N
r=new Uint8Array(0)
q=a.d
r=new A.ov(J.aq(t.j.a(q.i(0,"tokenizer.ggml.tokens")),s),A.q(q.i(0,"marian.unk_token_id")),A.q(q.i(0,"marian.eos_token_id")),A.w(s,t.S),r)
r.kF(a)
p=new A.og(r,o,p)
p.kE(a,!0)
return p},
E_(a,b){var s,r,q,p,o,n=A.d([],t.zm)
for(s=a.length,r=-1/0,q=0;q<s;++q){p=a[q]
o=n.length
if(o===b&&p<=r)continue
for(;;){if(!(o>0&&n[o-1].b<p))break;--o}B.a.ja(n,o,new A.m(q,p))
if(n.length>b)n.pop()
r=B.a.gD(n).b}return n},
og:function og(a,b,c){var _=this
_.a=a
_.z=_.y=_.x=_.w=_.r=_.f=_.e=_.d=_.c=_.b=$
_.Q=b
_.as=c},
on:function on(a){this.a=a},
ol:function ol(a){this.a=a},
ok:function ok(a,b){this.a=a
this.b=b},
om:function om(a){this.a=a},
oj:function oj(a,b){this.a=a
this.b=b},
oo:function oo(a,b,c){this.a=a
this.b=b
this.c=c},
ou:function ou(a,b){this.a=a
this.b=b},
op:function op(a,b){this.a=a
this.b=b},
oq:function oq(a,b){this.a=a
this.b=b},
or:function or(){},
os:function os(){},
ot:function ot(){},
oi:function oi(a,b,c){this.a=a
this.b=b
this.c=c},
oh:function oh(){},
cP:function cP(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
fA:function fA(a,b,c,d,e){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e},
ib:function ib(a,b,c,d,e){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e},
E1(a){var s=new A.oz(A.xi(a),A.w(t.N,t.S))
s.kH(a)
return s},
JE(a){var s,r,q,p,o,n,m,l
for(s=a.length,r=0,q=0;q<s;++q){p=a[q]
r+=p*p}if(r===0)return a
o=1/Math.sqrt(r)
for(n=a.$flags|0,m=0;m<s;++m){l=a[m]
n&2&&A.f(a)
a[m]=l*o}return a},
oz:function oz(a,b){var _=this
_.a=a
_.b=null
_.f=_.e=_.d=_.c=$
_.r=b},
oB:function oB(a){this.a=a},
oA:function oA(){},
E0(a,b,c){var s,r,q,p,o,n,m=new A.ow(),l=a.length
if(0>=l)return A.a(a,0)
s=m.$1(a[0])
for(r=b.length,q=c,p=B.fz;q<r;++q){if(!(q>=0))return A.a(b,q)
o=b[q]
s=(s^o)>>>0
if(s>=l)break
n=a[s]
if((n&2147483903)>>>0!==o)break
o=m.$1(n)
if(typeof o!=="number")return A.ab(o)
s=(s^o)>>>0
if((n&256)!==0&&s<l){if(!(s<l))return A.a(a,s)
p=new A.m(q-c+1,a[s]&2147483647)}}return p},
zC(a,b,c){var s=new A.oX(A.w(t.N,t.i))
s.kL(a,b,c)
return s},
ov:function ov(a,b,c,d,e){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=$
_.f=null
_.r=e},
ox:function ox(){},
ow:function ow(){},
oX:function oX(a){this.a=a
this.b=0
this.c=$},
A9(){var s=new A.kz()
$.x5()
s.fZ()
return new A.rS(s)},
jx:function jx(a,b){this.a=a
this.b=b},
rS:function rS(a){this.a=a},
jw:function jw(a){this.a=a},
xJ(a){var s=t.N,r=A.d([],t.cI),q=A.t("[!-/:-@\\[-`{-~\\p{P}]|[^\\s!-/:-@\\[-`{-~\\p{P}]+",!0,!1,!0),p=a.d
q=new A.qB(J.aq(t.j.a(p.i(0,"tokenizer.ggml.tokens")),s),A.q(p.i(0,"tokenizer.ggml.cls_token_id")),A.q(p.i(0,"tokenizer.ggml.separator_token_id")),A.q(p.i(0,"tokenizer.ggml.unknown_token_id")),A.w(s,t.S),r,q)
q.kU(a)
return q},
A2(a){var s,r,q,p,o,n,m,l=new A.as("")
for(s=a.length,r=!1,q=0,p="";q<s;++q){o=a[q]
if(o==="\\"&&q+1<s){++q
if(!(q<s))return A.a(a,q)
n=a[q]
A:{if("w"===n){m=r?"\\p{Alphabetic}\\p{M}\\p{Nd}\\p{Pc}":"[\\p{Alphabetic}\\p{M}\\p{Nd}\\p{Pc}]"
break A}if('"'===n||"'"===n){m=n
break A}m=o+n
break A}m=p+m
l.a=m
p=m
continue}if(o==="[")r=!0
if(o==="]")r=!1
p+=o
l.a=p}return A.t(l.p(0),!0,!1,!0)},
qB:function qB(a,b,c,d,e,f,g){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=0
_.r=!1
_.w=f
_.x=g},
qC:function qC(a){this.a=a},
p7:function p7(a,b){this.a=a
this.b=b},
jp:function jp(){},
h4:function h4(){},
mP:function mP(){},
mQ:function mQ(){},
mR:function mR(){},
B9(a,b){var s
if(t.q.b(a)&&"AbortError"===A.n(a.name))return new A.p7("Request aborted by `abortTrigger`",b)
if(!(a instanceof A.dB)){s=J.cH(a)
a=new A.dB(B.b.J(s,"TypeError: ")?B.b.L(s,11):s,b)}return a},
AZ(a,b,c){A.xn(A.B9(a,c),b)},
G1(a,b,c){return new A.ix(new A.ui(a,b,c),t.ua)},
fP(a,b,c,d){return A.Hi(a,b,c,d)},
Hi(a1,a2,a3,a4){var s=0,r=A.a5(t.H),q,p=2,o=[],n=[],m,l,k,j,i,h,g,f,e,d,c,b,a,a0
var $async$fP=A.a0(function(a5,a6){if(a5===1){o.push(a6)
s=p}for(;;)switch(s){case 0:p=3
i={}
h=A.u9(a2.body)
m=h==null?null:A.aa(h.getReader())
s=m==null?6:7
break
case 6:s=8
return A.C(a3.aO(),$async$fP)
case 8:n=[1]
s=4
break
case 7:i.a=null
i.b=i.c=!1
a3.sjt(new A.uK(i))
a3.sjq(new A.uL(i,a4,m,a1))
h=t.iT,g=a3.$ti.c,f=t.q,e=t.rK,d=t.hb
case 9:l=null
p=12
s=15
return A.C(A.wP(A.aa(m.read()),f),$async$fP)
case 15:l=a6
p=3
s=14
break
case 12:p=11
a0=o.pop()
k=A.au(a0)
j=A.bi(a0)
s=!i.c?16:17
break
case 16:i.b=!0
h=A.B9(k,a1)
g=t.hR.a(j)
f=a3.b
if(f>=4)A.l(a3.bZ())
if((f&1)!==0){f=a3.gbz()
f.bv(h,g==null?B.N:g)}s=18
return A.C(a3.aO(),$async$fP)
case 18:case 17:s=10
break
s=14
break
case 11:s=3
break
case 14:if(A.y6(l.done)){a3.oa()
s=10
break}else{b=l.value
b.toString
b=g.a(h.a(b))
a=a3.b
if(a>=4)A.l(a3.bZ())
if((a&1)!==0)a3.gbz().bL(b)}b=a3.b
s=((b&1)!==0?(a3.gbz().e&4)!==0:(b&2)===0)?19:20
break
case 19:b=i.a
s=21
return A.C((b==null?i.a=new A.cd(new A.U($.V,e),d):b).a,$async$fP)
case 21:case 20:if((a3.b&1)===0){s=10
break}s=9
break
case 10:n.push(5)
s=4
break
case 3:n=[2]
case 4:p=2
if(a4!=null)a4.$0()
s=n.pop()
break
case 5:case 1:return A.a3(q,r)
case 2:return A.a2(o.at(-1),r)}})
return A.a4($async$fP,r)},
p8:function p8(a,b){this.a=a
this.b=b},
eZ:function eZ(a){this.b=!1
this.c=a},
mY:function mY(a){this.a=a},
ui:function ui(a,b,c){this.a=a
this.b=b
this.c=c},
uK:function uK(a){this.a=a},
uL:function uL(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
f_:function f_(a){this.a=a},
mZ:function mZ(a){this.a=a},
z7(a,b){return new A.dB(a,b)},
dB:function dB(a,b){this.a=a
this.b=b},
xE(a,b){var s=new Uint8Array(0),r=$.C_()
if(!r.b.test(a))A.l(A.dz(a,"method","Not a valid method"))
r=t.N
return new A.kr(B.j,s,a,b,A.k4(new A.mP(),new A.mQ(),r,r))},
kr:function kr(a,b,c,d,e){var _=this
_.x=a
_.y=b
_.a=c
_.b=d
_.r=e
_.w=!1},
pa(a){var s=0,r=A.a5(t.ey),q,p,o,n,m,l,k,j
var $async$pa=A.a0(function(b,c){if(b===1)return A.a2(c,r)
for(;;)switch(s){case 0:s=3
return A.C(a.w.jI(),$async$pa)
case 3:p=c
o=a.b
n=a.a
m=a.e
l=a.c
k=A.JG(p)
j=p.length
k=new A.ks(k,n,o,l,j,m,!1,!0)
k.eo(o,j,m,!1,!0,l,n)
q=k
s=1
break
case 1:return A.a3(q,r)}})
return A.a4($async$pa,r)},
ks:function ks(a,b,c,d,e,f,g,h){var _=this
_.w=a
_.a=b
_.b=c
_.c=d
_.d=e
_.e=f
_.f=g
_.r=h},
EC(a,b,c,d,e,f,g,h){var s=new A.fm(A.BO(a),h,b,g,c,d,!1,!0)
s.eo(b,c,d,!1,!0,g,h)
return s},
fm:function fm(a,b,c,d,e,f,g,h){var _=this
_.w=a
_.a=b
_.b=c
_.c=d
_.d=e
_.e=f
_.f=g
_.r=h},
kB:function kB(a,b,c,d,e,f,g,h){var _=this
_.w=a
_.a=b
_.b=c
_.c=d
_.d=e
_.e=f
_.f=g
_.r=h},
cK:function cK(a,b){this.a=a
this.b=b},
Ec(a){return new A.ki(a)},
ki:function ki(a){this.a=a},
v:function v(){},
hJ:function hJ(){},
ag:function ag(a,b,c,d){var _=this
_.e=a
_.a=b
_.b=c
_.$ti=d},
P:function P(a,b,c){this.e=a
this.a=b
this.b=c},
HO(){return A.l(A.aF("Unsupported operation on parser reference"))},
F:function F(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.$ti=d},
dD:function dD(a,b){this.b=a
this.a=b},
el(a,b,c,d,e){return new A.hv(b,!1,a,d.h("@<0>").t(e).h("hv<1,2>"))},
hv:function hv(a,b,c,d){var _=this
_.b=a
_.c=b
_.a=c
_.$ti=d},
BH(a,b,c,d){var s,r,q,p,o=B.b.J(a,"^"),n=o?B.b.L(a,1):a,m=d?$.CL():$.CK()
A.xD(0,0,n.length,"start")
s=m.G(new A.cK(n,0)).gY()
r=A.BF(b?A.yn(s,d):s,d)
if(o)r=r instanceof A.d_?new A.d_(!r.a):new A.ke(r)
q=A.BP(a,d)
p=b?" (case-insensitive)":""
c="["+q+"]"+p+" expected"
return A.c8(r,c,d)},
AG(a){var s=A.c8(B.y,"input expected",a),r=t.N,q=t.kB,p=A.el(s,new A.um(a),!1,r,q)
return A.zO(A.xB(A.cX(A.d([A.eq(A.cn(s,A.Bi("-",!1,null,!1),s,r,r,r),new A.un(a),r,r,r,q),p],t.Du),null,q),0,9007199254740991,q),new A.jC("end of input expected"),null,t.nh)},
um:function um(a){this.a=a},
un:function un(a){this.a=a},
cp:function cp(){},
hQ:function hQ(a){this.a=a},
d_:function d_(a){this.a=a},
k7:function k7(a,b,c){this.a=a
this.b=b
this.c=c},
ke:function ke(a){this.a=a},
aS:function aS(a,b){this.a=a
this.b=b},
kp:function kp(a){this.a=a},
kP:function kP(){},
BP(a,b){var s=b?new A.aI(a):new A.bM(a)
return s.aX(s,new A.x0(),t.N).bD(0)},
x0:function x0(){},
Jj(a,b,c){var s=new A.bM(a),r=s.aX(s,new A.wO(),t.kB)
return A.BF(b?A.yn(r,!1):r,!1)},
BF(a,b){var s,r,q,p,o,n,m,l,k,j=A.T(a,t.kB)
j.$flags=1
s=j
B.a.ah(s,new A.wN())
r=A.d([],t.y1)
for(j=s.length,q=0;q<s.length;s.length===j||(0,A.o)(s),++q){p=s[q]
if(r.length===0)B.a.j(r,p)
else{o=B.a.gD(r)
n=o.b
if(n+1>=p.a){n=Math.max(n,p.b)
B.a.m(r,r.length-1,new A.aS(o.a,n))}else B.a.j(r,p)}}j=r.length
if(j===0)return B.c3
else if(j===1){if(0>=j)return A.a(r,0)
m=r[0]
j=m.a
if(j<=0){n=b?1114111:65535
n=m.b>=n}else n=!1
if(n)return B.y
else if(j===m.b)return new A.hQ(j)
else return m}else{l=B.c.K(B.a.gD(r).b-B.a.gE(r).a+32,3)
j=r.length
if(l>1024&&j*8<l>>>3){j=new A.kp(new Uint32Array(2*j))
j.kM(r)
return j}j=B.a.gE(r)
n=B.a.gD(r)
k=B.c.K(B.a.gD(r).b-B.a.gE(r).a+31+1,5)
j=new A.k7(j.a,n.b,new Uint32Array(k))
j.kC(r)
return j}},
yn(a,b){return new A.M(A.ID(a,b),t.dG)},
ID(a,b){return function(){var s=a,r=b
var q=0,p=1,o=[],n,m,l,k,j,i,h,g,f
return function $async$yn(c,d,e){if(d===1){o.push(e)
q=p}for(;;)switch(q){case 0:n=J.x(s)
case 2:if(!n.k()){q=3
break}m=n.gn()
q=4
return c.b=m,1
case 4:l=m.a
if(l<=0){k=m.b
k=k>=(r?1114111:65535)}else k=!1
if(k){q=2
break}m=m.b
case 5:if(!(l<=m)){q=7
break}j=A.a7(l)
i=j.toLowerCase()
h=j.toUpperCase()
g=r?new A.aI(i):new A.bM(i)
q=i!==j&&g.gl(g)===1?8:9
break
case 8:q=10
return c.b=new A.aS(g.gE(g),g.gE(g)),1
case 10:case 9:f=r?new A.aI(h):new A.bM(h)
q=h!==j&&f.gl(f)===1?11:12
break
case 11:q=13
return c.b=new A.aS(f.gE(f),f.gE(f)),1
case 13:case 12:case 6:++l
q=5
break
case 7:q=2
break
case 3:return 0
case 1:return c.c=o.at(-1),3}}}},
wO:function wO(){},
wN:function wN(){},
cX(a,b,c){var s=b==null?A.IG():b,r=A.T(a,c.h("v<0>"))
r.$flags=1
return new A.h8(s,r,c.h("h8<0>"))},
h8:function h8(a,b,c){this.b=a
this.a=b
this.$ti=c},
b5:function b5(){},
Er(a,b,c,d,e){return A.el(a,new A.p0(b,c,d,e),!1,c.h("@<0>").t(d).h("+(1,2)"),e)},
hL:function hL(a,b,c){this.a=a
this.b=b
this.$ti=c},
p0:function p0(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
cn(a,b,c,d,e,f){return new A.hM(a,b,c,d.h("@<0>").t(e).t(f).h("hM<1,2,3>"))},
eq(a,b,c,d,e,f){return A.el(a,new A.p1(b,c,d,e,f),!1,c.h("@<0>").t(d).t(e).h("+(1,2,3)"),f)},
hM:function hM(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.$ti=d},
p1:function p1(a,b,c,d,e){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e},
wX(a,b,c,d,e,f,g,h){return new A.hN(a,b,c,d,e.h("@<0>").t(f).t(g).t(h).h("hN<1,2,3,4>"))},
p2(a,b,c,d,e,f,g){return A.el(a,new A.p3(b,c,d,e,f,g),!1,c.h("@<0>").t(d).t(e).t(f).h("+(1,2,3,4)"),g)},
hN:function hN(a,b,c,d,e){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.$ti=e},
p3:function p3(a,b,c,d,e,f){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f},
BL(a,b,c,d,e,f,g,h,i,j){return new A.hO(a,b,c,d,e,f.h("@<0>").t(g).t(h).t(i).t(j).h("hO<1,2,3,4,5>"))},
zJ(a,b,c,d,e,f,g,h){return A.el(a,new A.p4(b,c,d,e,f,g,h),!1,c.h("@<0>").t(d).t(e).t(f).t(g).h("+(1,2,3,4,5)"),h)},
hO:function hO(a,b,c,d,e,f){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.$ti=f},
p4:function p4(a,b,c,d,e,f,g){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f
_.r=g},
Es(a,b,c,d,e,f,g,h,i,j,k){return A.el(a,new A.p5(b,c,d,e,f,g,h,i,j,k),!1,c.h("@<0>").t(d).t(e).t(f).t(g).t(h).t(i).t(j).h("+(1,2,3,4,5,6,7,8)"),k)},
hP:function hP(a,b,c,d,e,f,g,h,i){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f
_.r=g
_.w=h
_.$ti=i},
p5:function p5(a,b,c,d,e,f,g,h,i,j){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f
_.r=g
_.w=h
_.x=i
_.y=j},
ek:function ek(){},
cv:function cv(a,b,c){this.b=a
this.a=b
this.$ti=c},
zO(a,b,c,d){var s=c==null?new A.dC(null,t.cS):c,r=b==null?new A.dC(null,t.cS):b
return new A.hS(s,r,a,d.h("hS<0>"))},
hS:function hS(a,b,c,d){var _=this
_.b=a
_.c=b
_.a=c
_.$ti=d},
jC:function jC(a){this.a=a},
dC:function dC(a,b){this.a=a
this.$ti=b},
c8(a,b,c){var s
switch(c){case!1:s=a instanceof A.d_&&a.a?new A.jd(a,b):new A.fk(a,b)
break
case!0:s=a instanceof A.d_&&a.a?new A.je(a,b):new A.hX(a,b)
break
default:s=null}return s},
js:function js(){},
fk:function fk(a,b){this.a=a
this.b=b},
jd:function jd(a,b){this.a=a
this.b=b},
kC:function kC(a,b){this.a=a
this.b=b},
hX:function hX(a,b){this.a=a
this.b=b},
je:function je(a,b){this.a=a
this.b=b},
zK(a,b,c,d){if(a instanceof A.fk)return new A.kq(a.a,d,b,c)
else return new A.dD(d,A.xB(a,b,c,t.N))},
kq:function kq(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
bO:function bO(a,b,c,d,e){var _=this
_.e=a
_.b=b
_.c=c
_.a=d
_.$ti=e},
hs:function hs(){},
xB(a,b,c,d){return new A.hH(b,c,a,d.h("hH<0>"))},
hH:function hH(a,b,c,d){var _=this
_.b=a
_.c=b
_.a=c
_.$ti=d},
er:function er(){},
hG:function hG(a,b,c,d,e,f){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=0
_.r=!1
_.w=$
_.$ti=f},
bg:function bg(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
HN(a){var s=a.dr(0)
s.toString
switch(s){case"<":return"&lt;"
case"&":return"&amp;"
case"]]>":return"]]&gt;"
default:return A.y8(s)}},
Hz(a){var s=a.dr(0)
s.toString
switch(s){case"'":return"&apos;"
case"&":return"&amp;"
case"<":return"&lt;"
default:return A.y8(s)}},
Gk(a){var s=a.dr(0)
s.toString
switch(s){case'"':return"&quot;"
case"&":return"&amp;"
case"<":return"&lt;"
default:return A.y8(s)}},
y8(a){var s=t.V
return A.bV(new A.aI(a),s.h("c(i.E)").a(new A.ua()),s.h("i.E"),t.N).bD(0)},
kV:function kV(){},
ua:function ua(){},
GA(a,b){var s,r,q
for(s=a.length,r=b;r<s;++r){if(!(r>=0))return A.a(a,r)
q=a.charCodeAt(r)
if(q===59)return r
if(q===38)return-1}return-1},
dR:function dR(){},
aL:function aL(a,b,c){this.c=a
this.a=b
this.b=c},
c0:function c0(a,b){this.a=a
this.b=b},
r2:function r2(){},
l1:function l1(){},
xM(a,b,c){return new A.r9(c,a)},
r9:function r9(a,b){this.c=a
this.a=b},
ft(a,b,c){return new A.l6(b,c,$,$,$,a)},
l6:function l6(a,b,c,d,e,f){var _=this
_.b=a
_.c=b
_.z$=c
_.Q$=d
_.as$=e
_.a=f},
mn:function mn(){},
xO(a,b,c,d,e){return new A.l8(c,e,$,$,$,a)},
A4(a,b,c,d){return A.xO("Expected </"+a+">, but found </"+b+">",b,c,a,d)},
A5(a,b,c){return A.xO("Unexpected closing tag </"+a+">",a,b,null,c)},
ET(a,b,c){return A.xO("Missing closing tag </"+a+">",null,b,a,c)},
l8:function l8(a,b,c,d,e,f){var _=this
_.d=a
_.e=b
_.z$=c
_.Q$=d
_.as$=e
_.a=f},
mp:function mp(){},
EQ(a,b,c){return new A.l5(a)},
ER(a,b){if(!b.q(0,a.gba()))throw A.e(new A.l5("Got "+a.gba().p(0)+", but expected one of "+b.T(0,", ")))},
l5:function l5(a){this.a=a},
fr:function fr(a){this.a=a},
kW:function kW(a){this.a=a
this.b=$},
xN(a){var s=t.E4
return new A.ct(new A.a6(new A.fr(a),s.h("r(i.E)").a(new A.ra()),s.h("a6<i.E>")),s.h("c?(i.E)").a(new A.rb()),s.h("ct<i.E,c?>")).bD(0)},
ra:function ra(){},
rb:function rb(){},
qJ:function qJ(){},
fs:function fs(){},
qK:function qK(){},
dS:function dS(){},
di:function di(){},
r6:function r6(){},
r5:function r5(){},
r8:function r8(){},
aM:function aM(){},
rc:function rc(){},
bh:function bh(){},
l3:function l3(){},
dh:function dh(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.a$=d},
lU:function lU(){},
lV:function lV(){},
i2:function i2(a,b){this.a=a
this.a$=b},
kS:function kS(a,b){this.a=a
this.a$=b},
kT:function kT(){},
lW:function lW(){},
kU:function kU(a,b){this.c$=a
this.a$=b},
lX:function lX(){},
lY:function lY(){},
kX:function kX(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.a$=d},
lZ:function lZ(){},
xK(a){var s=B.b.J(a,"\ufeff")?B.b.L(a,1):a,r=t.Ad.a(new A.l_(s,B.a7,!0,!1,!0,!1,!0)),q=t.ha,p=A.d([],q)
r.a_(0,new A.me(new A.e8(t.en.a(B.a.gnG(p)),t.vc)).gjR())
q=A.r7(A.d([],q),t.D)
r=new A.kY(q)
t.CO.a(B.bn)
q.c!==$&&A.G()
q.c=r
q.d!==$&&A.G()
q.d=B.bn
q.F(0,p)
return r},
kY:function kY(a){this.b$=a},
m_:function m_(){},
dQ:function dQ(a,b,c,d,e){var _=this
_.a=a
_.b=b
_.b$=c
_.c$=d
_.a$=e},
m0:function m0(){},
m1:function m1(){},
m2:function m2(){},
m3:function m3(){},
m4:function m4(){},
a_:function a_(){},
mg:function mg(){},
mh:function mh(){},
mi:function mi(){},
mj:function mj(){},
mk:function mk(){},
ml:function ml(){},
mm:function mm(){},
l7:function l7(a,b,c){this.c=a
this.a=b
this.a$=c},
fu:function fu(a,b){this.a=a
this.a$=b},
kR:function kR(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.$ti=d},
fq:function fq(a,b){this.a=a
this.b=b},
A3(a,b){var s=A.BN(a)
return new A.j0(a,s.b,s.a,b)},
i3:function i3(){},
j0:function j0(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=d},
mc:function mc(){},
md:function md(){},
yk(a,b){if(a==="*")if(b==null||b==="*")return new A.vE()
else return new A.vF(b)
else if(b==null)return new A.vG(a)
else if(b==="*")return new A.vH(a)
else return new A.vI(a,b)},
vE:function vE(){},
vF:function vF(a){this.a=a},
vG:function vG(a){this.a=a},
vH:function vH(a){this.a=a},
vI:function vI(a,b){this.a=a
this.b=b},
l4:function l4(a){this.a=a},
ub:function ub(){},
r7(a,b){return new A.i4(a,a,b.h("i4<0>"))},
y4(a,b){return new A.mf(A.aR(t.D),A.d([],b.h("p<0>")),a,b.h("mf<0>"))},
i4:function i4(a,b,c){var _=this
_.b=a
_.d=_.c=$
_.a=b
_.$ti=c},
mf:function mf(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=$
_.$ti=d},
u_:function u_(a){this.a=a},
u0:function u0(){},
u1:function u1(a){this.a=a},
u2:function u2(){},
l9:function l9(){},
EU(a,b,c){return new A.la(a,B.a7,!1,B.aX)},
la:function la(a,b,c,d){var _=this
_.a=a
_.b=b
_.c=c
_.d=null
_.e=d},
rd:function rd(a,b){this.a=a
this.b=b},
mq:function mq(){},
kQ:function kQ(a,b,c,d,e,f,g,h,i,j){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f
_.r=g
_.w=h
_.x=i
_.y=j
_.as=_.Q=_.z=!1},
qH:function qH(){},
qI:function qI(){},
r3:function r3(){},
r4:function r4(){},
dj:function dj(){},
l2:function l2(){},
kZ:function kZ(a){this.a=a},
m8:function m8(a,b){this.a=a
this.b=b},
mr:function mr(){},
me:function me(a){this.a=a
this.b=null},
tZ:function tZ(){},
ms:function ms(){},
ao:function ao(){},
m9:function m9(){},
ma:function ma(){},
mb:function mb(){},
cz:function cz(a,b,c,d,e){var _=this
_.e=a
_.r$=b
_.e$=c
_.f$=d
_.d$=e},
cA:function cA(a,b,c,d,e){var _=this
_.e=a
_.r$=b
_.e$=c
_.f$=d
_.d$=e},
cb:function cb(a,b,c,d,e){var _=this
_.e=a
_.r$=b
_.e$=c
_.f$=d
_.d$=e},
cc:function cc(a,b,c,d,e,f,g){var _=this
_.e=a
_.f=b
_.r=c
_.r$=d
_.e$=e
_.f$=f
_.d$=g},
c_:function c_(a,b,c,d,e,f,g,h){var _=this
_.e=a
_.w$=b
_.x$=c
_.y$=d
_.r$=e
_.e$=f
_.f$=g
_.d$=h},
m5:function m5(){},
cB:function cB(a,b,c,d,e,f){var _=this
_.e=a
_.f=b
_.r$=c
_.e$=d
_.f$=e
_.d$=f},
bH:function bH(a,b,c,d,e,f,g,h,i,j){var _=this
_.e=a
_.f=b
_.r=c
_.w$=d
_.x$=e
_.y$=f
_.r$=g
_.e$=h
_.f$=i
_.d$=j},
mo:function mo(){},
ey:function ey(a,b,c,d,e,f){var _=this
_.e=a
_.f=b
_.r=$
_.r$=c
_.e$=d
_.f$=e
_.d$=f},
l_:function l_(a,b,c,d,e,f,g){var _=this
_.a=a
_.b=b
_.c=c
_.d=d
_.e=e
_.f=f
_.x=g},
qL:function qL(){},
l0:function l0(a){this.a=a},
qS:function qS(a){this.a=a},
r1:function r1(){},
qQ:function qQ(a){this.a=a},
qM:function qM(){},
qN:function qN(){},
qP:function qP(){},
qO:function qO(){},
qZ:function qZ(){},
qT:function qT(){},
qR:function qR(){},
qU:function qU(){},
r_:function r_(){},
r0:function r0(){},
qY:function qY(){},
qW:function qW(){},
qV:function qV(){},
qX:function qX(){},
vU:function vU(){},
e8:function e8(a,b){this.a=a
this.$ti=b},
aV:function aV(a,b,c,d,e,f,g){var _=this
_.a=a
_.b=b
_.c=c
_.d$=d
_.w$=e
_.x$=f
_.y$=g},
m6:function m6(){},
m7:function m7(){},
ex:function ex(){},
BQ(a){return v.mangledGlobalNames[a]},
BC(a,b,c){A.Ic(c,t.E,"T","max")
return Math.max(c.a(a),c.a(b))},
Dr(a){var s,r,q=a.length,p=0
for(;;){if(!(p<q&&p<4))break
if(p<3){if(!(p<q))return A.a(a,p)
s=a[p]===B.dk[p]}else{if(!(p<q))return A.a(a,p)
r=a[p]
s=r>48&&r<=57}if(!s)return!0;++p}return!1},
JK(a){if(a===0)return 0
else if(a<=3)return 4
else if(a<=6)return 8
else if(a<=9)return 16
else if(a<=12)return 32
return 64},
Iq(a,b,c,d,e,f,g,h){var s,r,q,p,o=g-3*h
if(o<0||o>h)throw A.e(A.bw("Stream split does not add up"))
for(s=0;s<4;++s){r=c[s]
q=d[s]
p=s===3?o:h
A.Bn(a,b,r,q,e,f+s*h,p)}},
G3(){var s,r,q=new Uint8Array(2048)
for(s=1;s<2048;++s){r=B.c.gcZ(s)
if(!(s<2048))return A.a(q,s)
q[s]=r-1}return q},
Il(a,b){var s,r,q,p,o=a.gU()
try{s=a.gl(a)
p=s
if(typeof p!=="number")return p.cH()
if(p<=0)return
p=s
if(typeof p!=="number")return p.bJ()
p=p<65536?s:65536
r=new Uint8Array(p)
while(!a.gan()){q=a.ea(r,0,J.L(r))
p=q
if(typeof p!=="number")return p.cH()
if(p<=0)break
b.bp(r,q)}}finally{a.aL(o)}},
AE(a){var s,r,q,p,o,n,m=new Uint32Array(256)
for(s=0;s<256;++s){for(r=s,q=0,p=0;p<8;++p){o=(r>>>1|(q&1)<<31)>>>0
q=q>>>1
if((r&1)!==0){r=(o^3615952706)>>>0
q=(q^3379320725)>>>0}else r=o}n=a?q:r
if(!(s<256))return A.a(m,s)
m[s]=n}return m},
AD(a){var s,r,q,p,o,n,m,l,k,j,i=new Uint32Array(2048)
B.n.a7(i,0,256,$.yM())
s=new Uint32Array(2048)
B.n.a7(s,0,256,$.yL())
for(r=1;r<8;++r)for(q=(r-1)*256,p=r*256,o=0;o<256;++o){n=q+o
if(!(n>=0&&n<2048))return A.a(i,n)
m=i[n]
l=s[n]
k=m&255
n=p+o
j=$.yM()[k]
if(!(n<2048))return A.a(i,n)
i[n]=((m>>>8|(l&255)<<24)^j)>>>0
j=$.yL()[k]
if(!(n<2048))return A.a(s,n)
s[n]=(l>>>8^j)>>>0}return a?s:i},
IK(a){var s=A.FQ(a,1)
return s},
FQ(a,b){var s,r,q,p,o,n,m,l,k,j,i,h,g,f=b&65535,e=b>>>16,d=a.length
for(s=d,r=0;s>0;){q=s<3800?s:3800
s-=q
p=r+q
o=p-8
for(;r<=o;f=g){if(!(r>=0&&r<d))return A.a(a,r)
f+=a[r]
n=r+1
if(!(n<d))return A.a(a,n)
m=f+a[n]
n=r+2
if(!(n<d))return A.a(a,n)
l=m+a[n]
n=r+3
if(!(n<d))return A.a(a,n)
k=l+a[n]
n=r+4
if(!(n<d))return A.a(a,n)
j=k+a[n]
n=r+5
if(!(n<d))return A.a(a,n)
i=j+a[n]
n=r+6
if(!(n<d))return A.a(a,n)
h=i+a[n]
n=r+7
if(!(n<d))return A.a(a,n)
g=h+a[n]
e=e+f+m+l+k+j+i+h+g
r+=8}for(;r<p;++r){if(!(r>=0&&r<d))return A.a(a,r)
f+=a[r]
e+=f}f=B.c.B(f,65521)
e=B.c.B(e,65521)}return(e<<16|f)>>>0},
Bu(a,b){return(B.x[(a^b)&255]^a>>>8)>>>0},
eN(a,b){var s,r,q,p=a.length
if(p>=32)return A.Ge(a,b)
b^=4294967295
for(s=p,r=0;s>=8;){q=r+1
if(!(r<p))return A.a(a,r)
b=B.x[(b^a[r])&255]^b>>>8
r=q+1
if(!(q<p))return A.a(a,q)
b=B.x[(b^a[q])&255]^b>>>8
q=r+1
if(!(r<p))return A.a(a,r)
b=B.x[(b^a[r])&255]^b>>>8
r=q+1
if(!(q<p))return A.a(a,q)
b=B.x[(b^a[q])&255]^b>>>8
q=r+1
if(!(r<p))return A.a(a,r)
b=B.x[(b^a[r])&255]^b>>>8
r=q+1
if(!(q<p))return A.a(a,q)
b=B.x[(b^a[q])&255]^b>>>8
q=r+1
if(!(r<p))return A.a(a,r)
b=B.x[(b^a[r])&255]^b>>>8
r=q+1
if(!(q<p))return A.a(a,q)
b=B.x[(b^a[q])&255]^b>>>8
s-=8}if(s>0)do{q=r+1
if(!(r<p))return A.a(a,r)
b=B.x[(b^a[r])&255]^b>>>8
if(--s,s>0){r=q
continue}else break}while(!0)
return(b^4294967295)>>>0},
G4(a){var s,r,q,p,o,n,m,l=new Uint32Array(8192)
for(s=0;s<256;++s){r=a[s]
if(!(s<8192))return A.a(l,s)
l[s]=r}for(q=1;q<32;++q)for(r=(q-1)*256,p=q*256,s=0;s<256;++s){o=r+s
if(!(o>=0&&o<8192))return A.a(l,o)
n=l[o]
o=p+s
m=l[n&255]
if(!(o<8192))return A.a(l,o)
l[o]=(n>>>8^m)>>>0}return l},
Ge(c8,c9){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8,b9,c0,c1,c2,c3,c4,c5,c6,c7=$.B8
if(c7==null)c7=$.B8=A.G4(B.x)
s=c8.length
r=J.xb(B.d.gA(c8),c8.byteOffset,s)
q=c9^4294967295
p=s-32
for(o=0;o<=p;){n=q^r.getUint32(o,!0)
m=r.getUint32(o+4,!0)
l=r.getUint32(o+8,!0)
k=r.getUint32(o+12,!0)
j=r.getUint32(o+16,!0)
i=r.getUint32(o+20,!0)
h=r.getUint32(o+24,!0)
g=r.getUint32(o+28,!0)
f=c7[7936+(n&255)]
e=c7[7680+(n>>>8&255)]
d=c7[7424+(n>>>16&255)]
c=7168+(n>>>24)
if(!(c<8192))return A.a(c7,c)
c=c7[c]
b=c7[6912+(m&255)]
a=c7[6656+(m>>>8&255)]
a0=c7[6400+(m>>>16&255)]
a1=6144+(m>>>24)
if(!(a1<8192))return A.a(c7,a1)
a1=c7[a1]
a2=c7[5888+(l&255)]
a3=c7[5632+(l>>>8&255)]
a4=c7[5376+(l>>>16&255)]
a5=5120+(l>>>24)
if(!(a5<8192))return A.a(c7,a5)
a5=c7[a5]
a6=c7[4864+(k&255)]
a7=c7[4608+(k>>>8&255)]
a8=c7[4352+(k>>>16&255)]
a9=4096+(k>>>24)
if(!(a9<8192))return A.a(c7,a9)
a9=c7[a9]
b0=c7[3840+(j&255)]
b1=c7[3584+(j>>>8&255)]
b2=c7[3328+(j>>>16&255)]
b3=3072+(j>>>24)
if(!(b3<8192))return A.a(c7,b3)
b3=c7[b3]
b4=c7[2816+(i&255)]
b5=c7[2560+(i>>>8&255)]
b6=c7[2304+(i>>>16&255)]
b7=2048+(i>>>24)
if(!(b7<8192))return A.a(c7,b7)
b7=c7[b7]
b8=c7[1792+(h&255)]
b9=c7[1536+(h>>>8&255)]
c0=c7[1280+(h>>>16&255)]
c1=1024+(h>>>24)
if(!(c1<8192))return A.a(c7,c1)
c1=c7[c1]
c2=c7[768+(g&255)]
c3=c7[512+(g>>>8&255)]
c4=c7[256+(g>>>16&255)]
c5=g>>>24
if(!(c5<8192))return A.a(c7,c5)
q=f^e^d^c^b^a^a0^a1^a2^a3^a4^a5^a6^a7^a8^a9^b0^b1^b2^b3^b4^b5^b6^b7^b8^b9^c0^c1^c2^c3^c4^c7[c5]
o+=32}for(;o<s;o=c6){c6=o+1
q=c7[(q^c8[o])&255]^q>>>8}return(q^4294967295)>>>0},
DL(a,b){var s=J.X(a)
if(s.gW(a))return null
return s.gD(a)},
dv(a,b){var s,r,q,p,o,n,m=B.er.i(0,A.mz(b))
m.toString
s=A.d([],t.t)
for(r=A.e2(a.toLowerCase()),q=r.length,p=0;p<r.length;r.length===q||(0,A.o)(r),++p){o=r[p]
if(A.j7(o)!==0||B.hw.q(0,o))continue
n=m.i(0,o)
if(n==null)B.a.j(s,o)
else B.a.F(s,n)}return A.bv(s,0,null)},
mz(a){var s,r=B.a.gE(a.split("-"))
A:{if("grc"===r||"el"===r||"cop"===r){s="greek"
break A}if("hbo"===r||"he"===r||"heb"===r||"arc"===r||"yi"===r){s="hebrew"
break A}if("ar"===r||"ara"===r||"fa"===r||"fas"===r||"per"===r||"ota"===r||"ur"===r){s="arabic"
break A}if("la"===r||"lat"===r){s="latin"
break A}if("de"===r||"deu"===r||"gmh"===r||"goh"===r||"gsw"===r){s="german"
break A}s="other"
break A}return s},
j7(a){var s,r,q,p,o
if(a<768)return 0
for(s=0,r=604;s<=r;){q=B.c.K(s+r,1)
p=q*3
if(!(p<1815))return A.a(B.J,p)
if(a<B.J[p])r=q-1
else{o=p+1
if(!(o<1815))return A.a(B.J,o)
if(a>B.J[o])s=q+1
else{p+=2
if(!(p<1815))return A.a(B.J,p)
return B.J[p]}}}return 0},
up(a,b){var s,r
if(a<192){B.a.j(b,a)
return}s=$.CI().i(0,a)
if(s!=null){A.up(s.a,b)
A.up(s.b,b)
return}r=$.CQ().i(0,a)
if(r==null)B.a.j(b,a)
else A.up(r,b)},
e2(a){var s,r,q,p,o,n,m,l,k=A.d([],t.t)
for(s=new A.fi(a);s.k();)A.up(s.d,k)
for(r=1;r<k.length;++r){q=A.j7(k[r])
if(q===255)q=0
if(q===0)continue
s=k.length
if(!(r<s))return A.a(k,r)
p=k[r]
o=r
for(;;){if(o>0){n=o-1
if(!(n<s))return A.a(k,n)
m=A.j7(k[n])
s=(m===255?0:m)>q}else s=!1
if(!s)break
l=o-1
s=k.length
if(!(l>=0&&l<s))return A.a(k,l)
n=k[l]
if(!(o>=0&&o<s))return A.a(k,o)
k[o]=n
o=l}if(!(o>=0&&o<k.length))return A.a(k,o)
k[o]=p}return k},
Bk(a){var s,r,q,p,o,n,m,l,k,j,i=A.e2(a),h=A.d([],t.t)
for(s=i.length,r=-1,q=0,p=0;p<i.length;i.length===s||(0,A.o)(i),++p){o=i[p]
n=A.j7(o)
if(n===255)n=0
if(r>=0){m=h.length
if(m-1!==r)l=q===0||q>=n
else l=!1
if(!l){k=$.Cz()
if(!(r<m))return A.a(h,r)
j=k.i(0,new A.m(h[r],o))
if(j!=null){B.a.m(h,r,j)
continue}}}if(n===0)r=h.length
B.a.j(h,o)
q=n}return A.bv(h,0,null)},
yy(){$.V.i(0,B.hJ)
return null},
JG(a){return a},
BO(a){return new A.f_(a)},
zr(a,b){var s,r,q,p,o,n,m,l
A.xD(0,0,b<=0?0:Math.min(b,a.length),"start")
s=a.length
r=Math.min(b,s)
for(q=1,p=1,o=0,n=0;n<r;++n){if(!(n<s))return A.a(a,n)
m=1
switch(a.charCodeAt(n)){case 10:++q
o=n+1
p=m
break
case 13:l=n+1
if(l<s&&a.charCodeAt(l)===10){if(b===l)return new A.eF(p+b-o,q)
n=l}++q
o=n+1
p=m
break}}return new A.eF(p+b-o,q)},
Jr(a,b){var s,r,q,p,o,n,m,l,k,j,i=A.w(t.zk,t.Ah)
a=A.AI(a,i,b)
s=A.d([a],t.C)
r=new A.is(t.bY)
r.j(0,a)
q=A.d([],t.yL)
for(p=t.z;o=s.length,o!==0;){if(0>=o)return A.a(s,-1)
n=s.pop()
for(o=n.gaC(),m=o.length,l=0;l<o.length;o.length===m||(0,A.o)(o),++l){k=o[l]
if(k instanceof A.F){j=A.AI(k,i,p)
B.a.j(q,new A.aD(n,k,j))
k=j}if(r.j(0,k))B.a.j(s,k)}}for(p=q.length,l=0;l<q.length;q.length===p||(0,A.o)(q),++l){o=q[l]
o.a.bc(o.b,o.c)}return a},
AI(a,b,c){var s,r,q,p,o,n=b.i(0,a)
if(n!=null)return c.h("v<0>").a(n)
s=A.aR(c.h("p9<0>"))
while(a instanceof A.F){r=b.i(0,a)
if(r!=null){c.h("v<0>").a(r)
a=r
break}else if(!s.j(0,a))throw A.e(A.be("Recursive references detected: "+s.p(0)))
q=a.c.$0()
a=q}for(q=A.Fc(s,s.r,s.$ti.c),p=q.$ti.c;q.k();){o=q.d
b.m(0,o==null?p.a(o):o,a)}return a},
Bi(a,b,c,d){var s=new A.bM(a),r=s.gaw(s),q=b?A.Jj(a,!0,!1):new A.hQ(r),p=A.BP(a,!1),o=b?" (case-insensitive)":""
c='"'+p+'"'+o+" expected"
return A.c8(q,c,!1)},
a9(a){var s
switch(a.length){case 0:s=new A.dC(a,t.jy)
break
case 1:s=A.Bi(a,!1,null,!1)
break
default:s=new A.kC(a,'"'+a+'" expected')
break}return s},
Jt(a,b){var s=t.ju
s.a(a)
s.a(b)
return a},
Ju(a,b){var s=t.ju
s.a(a)
return s.a(b)},
Js(a,b){var s=t.ju
s.a(a)
s.a(b)
return a.b<=b.b?b:a},
xL(a,b){var s=t.q9
return new A.a6(new A.i0(new A.fr(a),s),s.h("r(i.E)").a(A.yk(b,null)),s.h("a6<i.E>"))},
ES(a){var s
for(s=a.a$;s!=null;s=s.gbb())if(s instanceof A.dQ)return s
return null},
BD(a){var s,r,q,p,o,n=a.length,m=0
for(;;){if(m<n){s=a.charCodeAt(m)
s=!(s===9||s===10||s===13)}else s=!1
if(!s)break;++m}if(m===n)return a
r=new A.as("")
q=0
do{if(q<m)r.a+=B.b.v(a,q,m)
r.a+=" ";++m
p=m
for(;;){s=p<n
if(s){if(!(p>=0))return A.a(a,p)
o=a.charCodeAt(p)
o=!(o===9||o===10||o===13)}else o=!1
if(!o)break;++p}if(s){q=m
m=p
continue}else break}while(!0)
if(m<n)r.a+=B.b.L(a,m)
s=r.a
return s.charCodeAt(0)==0?s:s},
fV(a){var s,r,q,p,o=B.b.aT(a,"\r")
if(o<0)return a
s=a.length
r=0
q=""
do{q=(r<o?q+B.b.v(a,r,o):q)+"\n"
r=o+1
if(r<s){if(!(r>=0))return A.a(a,r)
p=a.charCodeAt(r)===10}else p=!1
if(p)++r
o=B.b.b9(a,"\r",r)}while(o>=0)
s=r<s?q+B.b.L(a,r):q
return s.charCodeAt(0)==0?s:s},
BN(a){var s,r=B.b.aT(a,":")
if(r>0){s=B.b.v(a,0,r)
return new A.fG(B.b.L(a,r+1),s)}return new A.fG(a,null)}},B={}
var w=[A,J,B]
var $={}
A.xr.prototype={}
J.jP.prototype={
H(a,b){return a===b},
gO(a){return A.fg(a)},
p(a){return"Instance of '"+A.km(a)+"'"},
gaA(a){return A.du(A.y9(this))}}
J.hj.prototype={
p(a){return String(a)},
k7(a,b){return b||a},
gO(a){return a?519018:218159},
gaA(a){return A.du(t.v)},
$iat:1,
$ir:1}
J.hk.prototype={
H(a,b){return null==b},
p(a){return"null"},
gO(a){return 0},
$iat:1,
$iaz:1}
J.hm.prototype={$iar:1}
J.dH.prototype={
gO(a){return 0},
p(a){return String(a)}}
J.kk.prototype={}
J.dN.prototype={}
J.d6.prototype={
p(a){var s=a[$.C0()]
if(s==null)s=a[$.x3()]
if(s==null)return this.kn(a)
return"JavaScript function for "+J.cH(s)},
$id2:1}
J.f9.prototype={
gO(a){return 0},
p(a){return String(a)}}
J.fa.prototype={
gO(a){return 0},
p(a){return String(a)}}
J.p.prototype={
c7(a,b){return new A.bR(a,A.J(a).h("@<1>").t(b).h("bR<1,2>"))},
j(a,b){A.J(a).c.a(b)
a.$flags&1&&A.f(a,29)
a.push(b)},
cE(a,b){a.$flags&1&&A.f(a,"removeAt",1)
if(b<0||b>=a.length)throw A.e(A.ko(b,null))
return a.splice(b,1)[0]},
ja(a,b,c){A.J(a).c.a(c)
a.$flags&1&&A.f(a,"insert",2)
if(b<0||b>a.length)throw A.e(A.ko(b,null))
a.splice(b,0,c)},
ca(a){a.$flags&1&&A.f(a,"removeLast",1)
if(a.length===0)throw A.e(A.j9(a,-1))
return a.pop()},
aH(a,b){var s
a.$flags&1&&A.f(a,"remove",1)
for(s=0;s<a.length;++s)if(J.H(a[s],b)){a.splice(s,1)
return!0}return!1},
ee(a,b){var s=A.J(a)
return new A.a6(a,s.h("r(1)").a(b),s.h("a6<1>"))},
F(a,b){var s
A.J(a).h("i<1>").a(b)
a.$flags&1&&A.f(a,"addAll",2)
if(Array.isArray(b)){this.l2(a,b)
return}for(s=J.x(b);s.k();)a.push(s.gn())},
l2(a,b){var s,r
t.zz.a(b)
s=b.length
if(s===0)return
if(a===b)throw A.e(A.av(a))
for(r=0;r<s;++r)a.push(b[r])},
bi(a){a.$flags&1&&A.f(a,"clear","clear")
a.length=0},
a_(a,b){var s,r
A.J(a).h("~(1)").a(b)
s=a.length
for(r=0;r<s;++r){b.$1(a[r])
if(a.length!==s)throw A.e(A.av(a))}},
aX(a,b,c){var s=A.J(a)
return new A.ai(a,s.t(c).h("1(2)").a(b),s.h("@<1>").t(c).h("ai<1,2>"))},
T(a,b){var s,r=A.af(a.length,"",!1,t.N)
for(s=0;s<a.length;++s)this.m(r,s,A.B(a[s]))
return r.join(b)},
bD(a){return this.T(a,"")},
aJ(a,b){return A.aK(a,0,A.bQ(b,"count",t.S),A.J(a).c)},
a9(a,b){return A.aK(a,b,null,A.J(a).c)},
bF(a,b){var s,r,q
A.J(a).h("1(1,1)").a(b)
s=a.length
if(s===0)throw A.e(A.E())
if(0>=s)return A.a(a,0)
r=a[0]
for(q=1;q<s;++q){r=b.$2(r,a[q])
if(s!==a.length)throw A.e(A.av(a))}return r},
ap(a,b,c,d){var s,r,q
d.a(b)
A.J(a).t(d).h("1(1,2)").a(c)
s=a.length
for(r=b,q=0;q<s;++q){r=c.$2(r,a[q])
if(a.length!==s)throw A.e(A.av(a))}return r},
bB(a,b,c){var s,r,q,p=A.J(a)
p.h("r(1)").a(b)
p.h("1()?").a(c)
s=a.length
for(r=0;r<s;++r){q=a[r]
if(b.$1(q))return q
if(a.length!==s)throw A.e(A.av(a))}if(c!=null)return c.$0()
throw A.e(A.E())},
e3(a,b){return this.bB(a,b,null)},
a4(a,b){if(!(b>=0&&b<a.length))return A.a(a,b)
return a[b]},
a8(a,b,c){if(b<0||b>a.length)throw A.e(A.aH(b,0,a.length,"start",null))
if(c==null)c=a.length
else if(c<b||c>a.length)throw A.e(A.aH(c,b,a.length,"end",null))
if(b===c)return A.d([],A.J(a))
return A.d(a.slice(b,c),A.J(a))},
h0(a,b){return this.a8(a,b,null)},
dn(a,b,c){A.bc(b,c,a.length)
return A.aK(a,b,c,A.J(a).c)},
gE(a){if(a.length>0)return a[0]
throw A.e(A.E())},
gD(a){var s=a.length
if(s>0)return a[s-1]
throw A.e(A.E())},
gaw(a){var s=a.length
if(s===1){if(0>=s)return A.a(a,0)
return a[0]}if(s===0)throw A.e(A.E())
throw A.e(A.xp())},
N(a,b,c,d,e){var s,r,q,p,o
A.J(a).h("i<1>").a(d)
a.$flags&2&&A.f(a,5)
A.bc(b,c,a.length)
s=c-b
if(s===0)return
A.aU(e,"skipCount")
if(t.j.b(d)){r=d
q=e}else{r=J.dx(d,e).aR(0,!1)
q=0}p=J.X(r)
if(q+s>p.gl(r))throw A.e(A.zi())
if(q<b)for(o=s-1;o>=0;--o)a[b+o]=p.i(r,q+o)
else for(o=0;o<s;++o)a[b+o]=p.i(r,q+o)},
a7(a,b,c,d){return this.N(a,b,c,d,0)},
bo(a,b,c,d){var s,r,q,p,o,n,m=this
A.J(a).h("i<1>").a(d)
a.$flags&1&&A.f(a,"replaceRange","remove from or add to")
A.bc(b,c,a.length)
if(!t.he.b(d))d=J.jc(d)
s=c-b
r=J.L(d)
q=b+r
p=a.length
if(s>=r){o=s-r
n=p-o
m.a7(a,b,q,d)
if(o!==0){m.N(a,q,n,a,c)
m.sl(a,n)}}else{n=p+(r-s)
a.length=n
m.N(a,q,n,a,c)
m.a7(a,b,q,d)}},
aN(a,b){var s,r
A.J(a).h("r(1)").a(b)
s=a.length
for(r=0;r<s;++r){if(b.$1(a[r]))return!0
if(a.length!==s)throw A.e(A.av(a))}return!1},
bk(a,b){var s,r
A.J(a).h("r(1)").a(b)
s=a.length
for(r=0;r<s;++r){if(!b.$1(a[r]))return!1
if(a.length!==s)throw A.e(A.av(a))}return!0},
gec(a){return new A.bY(a,A.J(a).h("bY<1>"))},
ah(a,b){var s,r,q,p,o,n=A.J(a)
n.h("b(1,1)?").a(b)
a.$flags&2&&A.f(a,"sort")
s=a.length
if(s<2)return
if(b==null)b=J.GE()
if(s===2){r=a[0]
q=a[1]
n=b.$2(r,q)
if(typeof n!=="number")return n.bd()
if(n>0){a[0]=q
a[1]=r}return}p=0
if(n.c.b(null))for(o=0;o<a.length;++o)if(a[o]===void 0){a[o]=null;++p}a.sort(A.fS(b,2))
if(p>0)this.nk(a,p)},
bu(a){return this.ah(a,null)},
nk(a,b){var s,r=a.length
for(;s=r-1,r>0;r=s)if(a[s]===null){a[s]=void 0;--b
if(b===0)break}},
b9(a,b,c){var s,r=a.length
if(c>=r)return-1
for(s=c;s<r;++s){if(!(s<a.length))return A.a(a,s)
if(J.H(a[s],b))return s}return-1},
aT(a,b){return this.b9(a,b,0)},
q(a,b){var s
for(s=0;s<a.length;++s)if(J.H(a[s],b))return!0
return!1},
gW(a){return a.length===0},
gad(a){return a.length!==0},
p(a){return A.nI(a,"[","]")},
aR(a,b){var s=A.J(a)
return b?A.d(a.slice(0),s):J.zk(a.slice(0),s.c)},
aF(a){return this.aR(a,!0)},
cb(a){return A.zq(a,A.J(a).c)},
gu(a){return new J.b0(a,a.length,A.J(a).h("b0<1>"))},
gO(a){return A.fg(a)},
gl(a){return a.length},
sl(a,b){a.$flags&1&&A.f(a,"set length","change the length of")
if(b<0)throw A.e(A.aH(b,0,null,"newLength",null))
if(b>a.length)A.J(a).c.a(null)
a.length=b},
i(a,b){if(!(b>=0&&b<a.length))throw A.e(A.j9(a,b))
return a[b]},
m(a,b,c){A.J(a).c.a(c)
a.$flags&2&&A.f(a)
if(!(b>=0&&b<a.length))throw A.e(A.j9(a,b))
a[b]=c},
pj(a,b,c){var s
A.J(a).h("r(1)").a(b)
if(c>=a.length)return-1
for(s=c;s<a.length;++s)if(b.$1(a[s]))return s
return-1},
j8(a,b){return this.pj(a,b,0)},
pm(a,b,c){var s
A.J(a).h("r(1)").a(b)
if(c==null)c=a.length-1
if(c<0)return-1
for(s=c;s>=0;--s){if(!(s<a.length))return A.a(a,s)
if(b.$1(a[s]))return s}return-1},
sD(a,b){var s,r
A.J(a).c.a(b)
s=a.length
if(s===0)throw A.e(A.E())
r=s-1
a.$flags&2&&A.f(a)
if(!(r>=0))return A.a(a,r)
a[r]=b},
$ibr:1,
$iI:1,
$ii:1,
$ih:1}
J.jQ.prototype={
q2(a){var s,r,q
if(!Array.isArray(a))return null
s=a.$flags|0
if((s&4)!==0)r="const, "
else if((s&2)!==0)r="unmodifiable, "
else r=(s&1)!==0?"fixed, ":""
q="Instance of '"+A.km(a)+"'"
if(r==="")return q
return q+" ("+r+"length: "+a.length+")"}}
J.nL.prototype={}
J.b0.prototype={
gn(){var s=this.d
return s==null?this.$ti.c.a(s):s},
k(){var s,r=this,q=r.a,p=q.length
if(r.b!==p){q=A.o(q)
throw A.e(q)}s=r.c
if(s>=p){r.d=null
return!1}r.d=q[s]
r.c=s+1
return!0},
$ia1:1}
J.f8.prototype={
aj(a,b){var s
A.eL(b)
if(a<b)return-1
else if(a>b)return 1
else if(a===b){if(a===0){s=this.ge7(b)
if(this.ge7(a)===s)return 0
if(this.ge7(a))return-1
return 1}return 0}else if(isNaN(a)){if(isNaN(b))return 0
return 1}else return-1},
ge7(a){return a===0?1/a<0:a<0},
gfY(a){var s
if(a>0)s=1
else s=a<0?-1:a
return s},
dg(a){var s
if(a>=-2147483648&&a<=2147483647)return a|0
if(isFinite(a)){s=a<0?Math.ceil(a):Math.floor(a)
return s+0}throw A.e(A.aF(""+a+".toInt()"))},
iL(a){var s,r
if(a>=0){if(a<=2147483647){s=a|0
return a===s?s:s+1}}else if(a>=-2147483648)return a|0
r=Math.ceil(a)
if(isFinite(r))return r
throw A.e(A.aF(""+a+".ceil()"))},
pd(a){var s,r
if(a>=0){if(a<=2147483647)return a|0}else if(a>=-2147483648){s=a|0
return a===s?s:s-1}r=Math.floor(a)
if(isFinite(r))return r
throw A.e(A.aF(""+a+".floor()"))},
fC(a){if(a>0){if(a!==1/0)return Math.round(a)}else if(a>-1/0)return 0-Math.round(0-a)
throw A.e(A.aF(""+a+".round()"))},
o8(a,b,c){if(B.c.aj(b,c)>0)throw A.e(A.e0(b))
if(this.aj(a,b)<0)return b
if(this.aj(a,c)>0)return c
return a},
dh(a,b){var s,r,q,p,o
if(b<2||b>36)throw A.e(A.aH(b,2,36,"radix",null))
s=a.toString(b)
r=s.length
q=r-1
if(!(q>=0))return A.a(s,q)
if(s.charCodeAt(q)!==41)return s
p=/^([\da-z]+)(?:\.([\da-z]+))?\(e\+(\d+)\)$/.exec(s)
if(p==null)A.l(A.aF("Unexpected toString result: "+s))
r=p.length
if(1>=r)return A.a(p,1)
s=p[1]
if(3>=r)return A.a(p,3)
o=+p[3]
r=p[2]
if(r!=null){s+=r
o-=r.length}return s+B.b.aB("0",o)},
p(a){if(a===0&&1/a<0)return"-0.0"
else return""+a},
gO(a){var s,r,q,p,o=a|0
if(a===o)return o&536870911
s=Math.abs(a)
r=Math.log(s)/0.6931471805599453|0
q=Math.pow(2,r)
p=s<1?s/q:q/s
return((p*9007199254740992|0)+(p*3542243181176521|0))*599197+r*1259&536870911},
B(a,b){var s=a%b
if(s===0)return 0
if(s>0)return s
if(b<0)return s-b
else return s+b},
aG(a,b){if((a|0)===a)if(b>=1||b<-1)return a/b|0
return this.im(a,b)},
I(a,b){return(a|0)===a?a/b|0:this.im(a,b)},
im(a,b){var s=a/b
if(s>=-2147483648&&s<=2147483647)return s|0
if(s>0){if(s!==1/0)return Math.floor(s)}else if(s>-1/0)return Math.ceil(s)
throw A.e(A.aF("Result of truncating division is "+A.B(s)+": "+A.B(a)+" ~/ "+b))},
al(a,b){if(b<0)throw A.e(A.e0(b))
return b>31?0:a<<b>>>0},
ai(a,b){return b>31?0:a<<b>>>0},
K(a,b){var s
if(a>0)s=this.dR(a,b)
else{s=b>31?31:b
s=a>>s>>>0}return s},
cT(a,b){if(0>b)throw A.e(A.e0(b))
return this.dR(a,b)},
dR(a,b){return b>31?0:a>>>b},
dt(a,b){if(b<0)throw A.e(A.e0(b))
return this.nq(a,b)},
nq(a,b){if(b>31)return 0
return a>>>b},
gaA(a){return A.du(t.E)},
$ibS:1,
$iu:1,
$ib4:1}
J.f7.prototype={
gfY(a){var s
if(a>0)s=1
else s=a<0?-1:a
return s},
gcZ(a){var s,r=a<0?-a-1:a,q=r
for(s=32;q>=4294967296;){q=this.I(q,4294967296)
s+=32}return s-Math.clz32(q)},
gaA(a){return A.du(t.S)},
$iat:1,
$ib:1}
J.hl.prototype={
gaA(a){return A.du(t.i)},
$iat:1}
J.dF.prototype={
cY(a,b,c){var s=b.length
if(c>s)throw A.e(A.aH(c,0,s,null,null))
return new A.lJ(b,a,c)},
am(a,b){return this.cY(a,b,0)},
jn(a,b,c){var s,r,q,p,o=null
if(c<0||c>b.length)throw A.e(A.aH(c,0,b.length,o,o))
s=a.length
r=b.length
if(c+s>r)return o
for(q=0;q<s;++q){p=c+q
if(!(p>=0&&p<r))return A.a(b,p)
if(b.charCodeAt(p)!==a.charCodeAt(q))return o}return new A.fn(c,a)},
a5(a,b){return a+b},
aD(a,b){var s=b.length,r=a.length
if(s>r)return!1
return b===this.L(a,r-s)},
fA(a,b,c){A.xD(0,0,a.length,"startIndex")
return A.fX(a,b,c,0)},
bK(a,b){var s
if(typeof b=="string")return A.d(a.split(b),t.s)
else{if(b instanceof A.d5){s=b.e
s=!(s==null?b.e=b.lo():s)}else s=!1
if(s)return A.d(a.split(b.b),t.s)
else return this.lG(a,b)}},
bo(a,b,c,d){var s=A.bc(b,c,a.length)
return A.yx(a,b,s,d)},
lG(a,b){var s,r,q,p,o,n,m=A.d([],t.s)
for(s=J.xa(b,a),s=s.gu(s),r=0,q=1;s.k();){p=s.gn()
o=p.gcM()
n=p.gbS()
q=n-o
if(q===0&&r===o)continue
B.a.j(m,this.v(a,r,o))
r=n}if(r<a.length||q>0)B.a.j(m,this.L(a,r))
return m},
aa(a,b,c){var s
if(c<0||c>a.length)throw A.e(A.aH(c,0,a.length,null,null))
if(typeof b=="string"){s=c+b.length
if(s>a.length)return!1
return b===a.substring(c,s)}return J.Dg(b,a,c)!=null},
J(a,b){return this.aa(a,b,0)},
v(a,b,c){return a.substring(b,A.bc(b,c,a.length))},
L(a,b){return this.v(a,b,null)},
jJ(a){return a.toLowerCase()},
Z(a){var s,r,q,p=a.trim(),o=p.length
if(o===0)return p
if(0>=o)return A.a(p,0)
if(p.charCodeAt(0)===133){s=J.zm(p,1)
if(s===o)return""}else s=0
r=o-1
if(!(r>=0))return A.a(p,r)
q=p.charCodeAt(r)===133?J.zn(p,r):o
if(s===0&&q===o)return p
return p.substring(s,q)},
q1(a){var s=a.trimStart(),r=s.length
if(r===0)return s
if(0>=r)return A.a(s,0)
if(s.charCodeAt(0)!==133)return s
return s.substring(J.zm(s,1))},
ed(a){var s,r=a.trimEnd(),q=r.length
if(q===0)return r
s=q-1
if(!(s>=0))return A.a(r,s)
if(r.charCodeAt(s)!==133)return r
return r.substring(0,J.zn(r,s))},
aB(a,b){var s,r
if(0>=b)return""
if(b===1||a.length===0)return a
if(b!==b>>>0)throw A.e(B.c_)
for(s=a,r="";;){if((b&1)===1)r=s+r
b=b>>>1
if(b===0)break
s+=s}return r},
bE(a,b,c){var s=b-a.length
if(s<=0)return a
return this.aB(c,s)+a},
b9(a,b,c){var s
if(c<0||c>a.length)throw A.e(A.aH(c,0,a.length,null,null))
s=a.indexOf(b,c)
return s},
aT(a,b){return this.b9(a,b,0)},
jh(a,b,c){var s,r
if(c==null)c=a.length
else if(c<0||c>a.length)throw A.e(A.aH(c,0,a.length,null,null))
s=b.length
r=a.length
if(c+s>r)c=r-s
return a.lastIndexOf(b,c)},
jg(a,b){return this.jh(a,b,null)},
q(a,b){return A.Jx(a,b,0)},
aj(a,b){var s
A.n(b)
if(a===b)s=0
else s=a<b?-1:1
return s},
p(a){return a},
gO(a){var s,r,q
for(s=a.length,r=0,q=0;q<s;++q){r=r+a.charCodeAt(q)&536870911
r=r+((r&524287)<<10)&536870911
r^=r>>6}r=r+((r&67108863)<<3)&536870911
r^=r>>11
return r+((r&16383)<<15)&536870911},
gaA(a){return A.du(t.N)},
gl(a){return a.length},
i(a,b){if(!(b>=0&&b<a.length))throw A.e(A.j9(a,b))
return a[b]},
$ibr:1,
$iat:1,
$ibS:1,
$ikj:1,
$ic:1}
A.ig.prototype={
j(a,b){var s,r,q,p,o,n,m,l=this
t.L.a(b)
s=J.X(b)
r=s.gl(b)
if(r===0)return
q=l.a+r
if(l.b.length<q)l.hH(q)
if(t.p.b(b))B.d.a7(l.b,l.a,q,b)
else for(p=0;p<r;++p){o=l.b
n=l.a+p
m=s.i(b,p)
o.$flags&2&&A.f(o)
if(!(n>=0&&n<o.length))return A.a(o,n)
o[n]=m}l.a=q},
nH(a){var s=this,r=s.b,q=s.a
if(r.length===q)s.hH(q)
r=s.b
q=s.a
r.$flags&2&&A.f(r)
if(!(q>=0&&q<r.length))return A.a(r,q)
r[q]=a
s.a=q+1},
hH(a){var s,r,q,p=a*2
if(p<1024)p=1024
else{s=p-1
s|=B.c.K(s,1)
s|=s>>>2
s|=s>>>4
s|=s>>>8
p=((s|s>>>16)>>>0)+1}r=new Uint8Array(p)
q=this.b
B.d.a7(r,0,q.length,q)
this.b=r},
bt(){var s,r=this
if(r.a===0)return $.mB()
s=J.cU(B.d.gA(r.b),r.b.byteOffset,r.a)
r.a=0
r.b=$.mB()
return s},
gl(a){return this.a},
$ixk:1}
A.ce.prototype={
j(a,b){var s
t.L.a(b)
s=t.p.b(b)?b:new Uint8Array(A.ak(b))
B.a.j(this.b,s)
this.a=this.a+s.length},
bt(){var s,r,q,p,o,n,m,l=this,k=l.a
if(k===0)return $.mB()
s=l.b
r=s.length
if(r===1){if(0>=r)return A.a(s,0)
q=s[0]
l.a=0
B.a.bi(s)
return q}q=new Uint8Array(k)
for(p=0,o=0;o<s.length;s.length===r||(0,A.o)(s),++o,p=m){n=s[o]
m=p+n.length
B.d.a7(q,p,m,n)}l.a=0
B.a.bi(s)
return q},
gl(a){return this.a},
$ixk:1}
A.dT.prototype={
gu(a){return new A.h7(J.x(this.gb6()),A.j(this).h("h7<1,2>"))},
gl(a){return J.L(this.gb6())},
gW(a){return J.cV(this.gb6())},
gad(a){return J.xd(this.gb6())},
a9(a,b){var s=A.j(this)
return A.f0(J.dx(this.gb6(),b),s.c,s.y[1])},
aJ(a,b){var s=A.j(this)
return A.f0(J.eU(this.gb6(),b),s.c,s.y[1])},
a4(a,b){return A.j(this).y[1].a(J.fY(this.gb6(),b))},
gE(a){return A.j(this).y[1].a(J.jb(this.gb6()))},
gD(a){return A.j(this).y[1].a(J.fZ(this.gb6()))},
q(a,b){return J.D7(this.gb6(),b)},
p(a){return J.cH(this.gb6())}}
A.h7.prototype={
k(){return this.a.k()},
gn(){return this.$ti.y[1].a(this.a.gn())},
$ia1:1}
A.e6.prototype={
gb6(){return this.a}}
A.ii.prototype={$iI:1}
A.id.prototype={
i(a,b){return this.$ti.y[1].a(J.al(this.a,b))},
m(a,b,c){var s=this.$ti
J.dw(this.a,b,s.c.a(s.y[1].a(c)))},
sl(a,b){J.Dh(this.a,b)},
j(a,b){var s=this.$ti
J.by(this.a,s.c.a(s.y[1].a(b)))},
ah(a,b){var s
this.$ti.h("b(2,2)?").a(b)
s=b==null?null:new A.rV(this,b)
J.yX(this.a,s)},
ca(a){return this.$ti.y[1].a(J.xg(this.a))},
dn(a,b,c){var s=this.$ti
return A.f0(J.De(this.a,b,c),s.c,s.y[1])},
N(a,b,c,d,e){var s=this.$ti
J.yW(this.a,b,c,A.f0(s.h("i<2>").a(d),s.y[1],s.c),e)},
a7(a,b,c,d){return this.N(0,b,c,d,0)},
$iI:1,
$ih:1}
A.rV.prototype={
$2(a,b){var s=this.a.$ti,r=s.c
r.a(a)
r.a(b)
s=s.y[1]
return this.b.$2(s.a(a),s.a(b))},
$S(){return this.a.$ti.h("b(1,1)")}}
A.bR.prototype={
c7(a,b){return new A.bR(this.a,this.$ti.h("@<1>").t(b).h("bR<1,2>"))},
gb6(){return this.a}}
A.e7.prototype={
dZ(a,b,c){return new A.e7(this.a,this.$ti.h("@<1,2>").t(b).t(c).h("e7<1,2,3,4>"))},
S(a){return this.a.S(a)},
i(a,b){return this.$ti.h("4?").a(this.a.i(0,b))},
m(a,b,c){var s=this.$ti
s.y[2].a(b)
s.y[3].a(c)
this.a.m(0,s.c.a(b),s.y[1].a(c))},
aH(a,b){return this.$ti.h("4?").a(this.a.aH(0,b))},
a_(a,b){this.a.a_(0,new A.n2(this,this.$ti.h("~(3,4)").a(b)))},
gae(){var s=this.$ti
return A.f0(this.a.gae(),s.c,s.y[2])},
gbG(){var s=this.$ti
return A.f0(this.a.gbG(),s.y[1],s.y[3])},
gl(a){var s=this.a
return s.gl(s)},
gW(a){var s=this.a
return s.gW(s)},
gad(a){var s=this.a
return s.gad(s)},
bW(a,b,c){var s,r=this,q=r.$ti
q.y[2].a(a)
q.h("4(4)").a(b)
q.h("4()?").a(c)
q.c.a(a)
s=c==null?null:new A.n3(r,c)
return q.y[3].a(r.a.bW(a,new A.n4(r,b),s))},
gar(){return this.a.gar().aX(0,new A.n1(this),this.$ti.h("am<3,4>"))}}
A.n2.prototype={
$2(a,b){var s=this.a.$ti
s.c.a(a)
s.y[1].a(b)
this.b.$2(s.y[2].a(a),s.y[3].a(b))},
$S(){return this.a.$ti.h("~(1,2)")}}
A.n4.prototype={
$1(a){var s=this.a.$ti,r=s.y[1]
return r.a(this.b.$1(s.y[3].a(r.a(a))))},
$S(){return this.a.$ti.h("2(2)")}}
A.n3.prototype={
$0(){return this.a.$ti.y[1].a(this.b.$0())},
$S(){return this.a.$ti.h("2()")}}
A.n1.prototype={
$1(a){var s=this.a.$ti
s.h("am<1,2>").a(a)
return new A.am(s.y[2].a(a.a),s.y[3].a(a.b),s.h("am<3,4>"))},
$S(){return this.a.$ti.h("am<3,4>(am<1,2>)")}}
A.dG.prototype={
p(a){return"LateInitializationError: "+this.a}}
A.bM.prototype={
gl(a){return this.a.length},
i(a,b){var s=this.a
if(!(b>=0&&b<s.length))return A.a(s,b)
return s.charCodeAt(b)}}
A.wI.prototype={
$0(){return A.zc(null,t.H)},
$S:63}
A.pc.prototype={}
A.I.prototype={}
A.S.prototype={
gu(a){var s=this
return new A.Q(s,s.gl(s),A.j(s).h("Q<S.E>"))},
a_(a,b){var s,r,q=this
A.j(q).h("~(S.E)").a(b)
s=q.gl(q)
for(r=0;r<s;++r){b.$1(q.a4(0,r))
if(s!==q.gl(q))throw A.e(A.av(q))}},
gW(a){return this.gl(this)===0},
gE(a){if(this.gl(this)===0)throw A.e(A.E())
return this.a4(0,0)},
gD(a){var s=this
if(s.gl(s)===0)throw A.e(A.E())
return s.a4(0,s.gl(s)-1)},
q(a,b){var s,r=this,q=r.gl(r)
for(s=0;s<q;++s){if(J.H(r.a4(0,s),b))return!0
if(q!==r.gl(r))throw A.e(A.av(r))}return!1},
aN(a,b){var s,r,q=this
A.j(q).h("r(S.E)").a(b)
s=q.gl(q)
for(r=0;r<s;++r){if(b.$1(q.a4(0,r)))return!0
if(s!==q.gl(q))throw A.e(A.av(q))}return!1},
T(a,b){var s,r,q,p=this,o=p.gl(p)
if(b.length!==0){if(o===0)return""
s=A.B(p.a4(0,0))
if(o!==p.gl(p))throw A.e(A.av(p))
for(r=s,q=1;q<o;++q){r=r+b+A.B(p.a4(0,q))
if(o!==p.gl(p))throw A.e(A.av(p))}return r.charCodeAt(0)==0?r:r}else{for(q=0,r="";q<o;++q){r+=A.B(p.a4(0,q))
if(o!==p.gl(p))throw A.e(A.av(p))}return r.charCodeAt(0)==0?r:r}},
bD(a){return this.T(0,"")},
aX(a,b,c){var s=A.j(this)
return new A.ai(this,s.t(c).h("1(S.E)").a(b),s.h("@<S.E>").t(c).h("ai<1,2>"))},
bF(a,b){var s,r,q,p=this
A.j(p).h("S.E(S.E,S.E)").a(b)
s=p.gl(p)
if(s===0)throw A.e(A.E())
r=p.a4(0,0)
for(q=1;q<s;++q){r=b.$2(r,p.a4(0,q))
if(s!==p.gl(p))throw A.e(A.av(p))}return r},
ap(a,b,c,d){var s,r,q,p=this
d.a(b)
A.j(p).t(d).h("1(1,S.E)").a(c)
s=p.gl(p)
for(r=b,q=0;q<s;++q){r=c.$2(r,p.a4(0,q))
if(s!==p.gl(p))throw A.e(A.av(p))}return r},
a9(a,b){return A.aK(this,b,null,A.j(this).h("S.E"))},
aJ(a,b){return A.aK(this,0,A.bQ(b,"count",t.S),A.j(this).h("S.E"))},
aR(a,b){var s=A.j(this).h("S.E")
if(b)s=A.T(this,s)
else{s=A.T(this,s)
s.$flags=1
s=s}return s},
aF(a){return this.aR(0,!0)},
cb(a){var s,r=this,q=A.k5(A.j(r).h("S.E"))
for(s=0;s<r.gl(r);++s)q.j(0,r.a4(0,s))
return q}}
A.eu.prototype={
kO(a,b,c,d){var s,r=this.b
A.aU(r,"start")
s=this.c
if(s!=null){A.aU(s,"end")
if(r>s)throw A.e(A.aH(r,0,s,"start",null))}},
glI(){var s=J.L(this.a),r=this.c
if(r==null||r>s)return s
return r},
gnv(){var s=J.L(this.a),r=this.b
if(r>s)return s
return r},
gl(a){var s,r=J.L(this.a),q=this.b
if(q>=r)return 0
s=this.c
if(s==null||s>=r)return r-q
return s-q},
a4(a,b){var s=this,r=s.gnv()+b
if(b<0||r>=s.glI())throw A.e(A.jL(b,s.gl(0),s,null,"index"))
return J.fY(s.a,r)},
a9(a,b){var s,r,q=this
A.aU(b,"count")
s=q.b+b
r=q.c
if(r!=null&&s>=r)return new A.d1(q.$ti.h("d1<1>"))
return A.aK(q.a,s,r,q.$ti.c)},
aJ(a,b){var s,r,q,p=this
A.aU(b,"count")
s=p.c
r=p.b
q=r+b
if(s==null)return A.aK(p.a,r,q,p.$ti.c)
else{if(s<q)return p
return A.aK(p.a,r,q,p.$ti.c)}},
aR(a,b){var s,r,q,p=this,o=p.b,n=p.a,m=J.X(n),l=m.gl(n),k=p.c
if(k!=null&&k<l)l=k
s=l-o
if(s<=0){n=p.$ti.c
return b?J.nK(0,n):J.nJ(0,n)}r=A.af(s,m.a4(n,o),b,p.$ti.c)
for(q=1;q<s;++q){B.a.m(r,q,m.a4(n,o+q))
if(m.gl(n)<l)throw A.e(A.av(p))}return r},
aF(a){return this.aR(0,!0)}}
A.Q.prototype={
gn(){var s=this.d
return s==null?this.$ti.c.a(s):s},
k(){var s,r=this,q=r.a,p=J.X(q),o=p.gl(q)
if(r.b!==o)throw A.e(A.av(q))
s=r.c
if(s>=o){r.d=null
return!1}r.d=p.a4(q,s);++r.c
return!0},
$ia1:1}
A.ct.prototype={
gu(a){return new A.hw(J.x(this.a),this.b,A.j(this).h("hw<1,2>"))},
gl(a){return J.L(this.a)},
gW(a){return J.cV(this.a)},
gE(a){return this.b.$1(J.jb(this.a))},
gD(a){return this.b.$1(J.fZ(this.a))},
a4(a,b){return this.b.$1(J.fY(this.a,b))}}
A.ec.prototype={$iI:1}
A.hw.prototype={
k(){var s=this,r=s.b
if(r.k()){s.a=s.c.$1(r.gn())
return!0}s.a=null
return!1},
gn(){var s=this.a
return s==null?this.$ti.y[1].a(s):s},
$ia1:1}
A.ai.prototype={
gl(a){return J.L(this.a)},
a4(a,b){return this.b.$1(J.fY(this.a,b))}}
A.a6.prototype={
gu(a){return new A.bZ(J.x(this.a),this.b,this.$ti.h("bZ<1>"))},
aX(a,b,c){var s=this.$ti
return new A.ct(this,s.t(c).h("1(2)").a(b),s.h("@<1>").t(c).h("ct<1,2>"))}}
A.bZ.prototype={
k(){var s,r
for(s=this.a,r=this.b;s.k();)if(r.$1(s.gn()))return!0
return!1},
gn(){return this.a.gn()},
$ia1:1}
A.ee.prototype={
gu(a){return new A.he(J.x(this.a),this.b,B.ap,this.$ti.h("he<1,2>"))}}
A.he.prototype={
gn(){var s=this.d
return s==null?this.$ti.y[1].a(s):s},
k(){var s,r,q=this,p=q.c
if(p==null)return!1
for(s=q.a,r=q.b;!p.k();){q.d=null
if(s.k()){q.c=null
p=J.x(r.$1(s.gn()))
q.c=p}else return!1}q.d=q.c.gn()
return!0},
$ia1:1}
A.ev.prototype={
gu(a){var s=this.a
return new A.hV(s.gu(s),this.b,A.j(this).h("hV<1>"))}}
A.hb.prototype={
gl(a){var s=this.a,r=s.gl(s)
s=this.b
if(r>s)return s
return r},
$iI:1}
A.hV.prototype={
k(){if(--this.b>=0)return this.a.k()
this.b=-1
return!1},
gn(){if(this.b<0){this.$ti.c.a(null)
return null}return this.a.gn()},
$ia1:1}
A.dc.prototype={
a9(a,b){A.dA(b,"count",t.S)
A.aU(b,"count")
return new A.dc(this.a,this.b+b,A.j(this).h("dc<1>"))},
gu(a){var s=this.a
return new A.hR(s.gu(s),this.b,A.j(this).h("hR<1>"))}}
A.f3.prototype={
gl(a){var s=this.a,r=s.gl(s)-this.b
if(r>=0)return r
return 0},
a9(a,b){A.dA(b,"count",t.S)
A.aU(b,"count")
return new A.f3(this.a,this.b+b,this.$ti)},
$iI:1}
A.hR.prototype={
k(){var s,r
for(s=this.a,r=0;r<this.b;++r)s.k()
this.b=0
return s.k()},
gn(){return this.a.gn()},
$ia1:1}
A.d1.prototype={
gu(a){return B.ap},
gW(a){return!0},
gl(a){return 0},
gE(a){throw A.e(A.E())},
gD(a){throw A.e(A.E())},
a4(a,b){throw A.e(A.aH(b,0,0,"index",null))},
q(a,b){return!1},
aN(a,b){this.$ti.h("r(1)").a(b)
return!1},
aX(a,b,c){this.$ti.t(c).h("1(2)").a(b)
return new A.d1(c.h("d1<0>"))},
bF(a,b){this.$ti.h("1(1,1)").a(b)
throw A.e(A.E())},
a9(a,b){A.aU(b,"count")
return this},
aJ(a,b){A.aU(b,"count")
return this},
aR(a,b){var s=this.$ti.c
return b?J.nK(0,s):J.nJ(0,s)},
aF(a){return this.aR(0,!0)}}
A.hc.prototype={
k(){return!1},
gn(){throw A.e(A.E())},
$ia1:1}
A.i0.prototype={
gu(a){return new A.i1(J.x(this.a),this.$ti.h("i1<1>"))}}
A.i1.prototype={
k(){var s,r
for(s=this.a,r=this.$ti.c;s.k();)if(r.b(s.gn()))return!0
return!1},
gn(){return this.$ti.c.a(this.a.gn())},
$ia1:1}
A.d4.prototype={
gl(a){return J.L(this.a)},
gW(a){return J.cV(this.a)},
gad(a){return J.xd(this.a)},
gE(a){return new A.m(this.b,J.jb(this.a))},
a4(a,b){return new A.m(b+this.b,J.fY(this.a,b))},
q(a,b){var s,r,q,p=null,o=null,n=!1
if(t.wD.b(b)){s=b.a
if(A.dZ(s)){A.q(s)
r=b.b
n=s>=this.b
o=r
p=s}}if(n){if(typeof p!=="number")return p.ce()
n=J.dx(this.a,p-this.b)
q=n.gu(n)
return q.k()&&J.H(q.gn(),o)}return!1},
aJ(a,b){A.dA(b,"count",t.S)
A.aU(b,"count")
return new A.d4(J.eU(this.a,b),this.b,A.j(this).h("d4<1>"))},
a9(a,b){A.dA(b,"count",t.S)
A.aU(b,"count")
return new A.d4(J.dx(this.a,b),b+this.b,A.j(this).h("d4<1>"))},
gu(a){return new A.y(J.x(this.a),this.b,A.j(this).h("y<1>"))}}
A.eb.prototype={
gD(a){var s,r=this.a,q=J.X(r),p=q.gl(r)
if(p<=0)throw A.e(A.E())
s=q.gD(r)
if(p!==q.gl(r))throw A.e(A.av(this))
return new A.m(p-1+this.b,s)},
q(a,b){var s,r,q,p,o=null,n=null,m=!1
if(t.wD.b(b)){s=b.a
if(A.dZ(s)){A.q(s)
r=b.b
m=s>=this.b
n=r
o=s}}if(m){if(typeof o!=="number")return o.ce()
q=o-this.b
m=this.a
p=J.X(m)
return q<p.gl(m)&&J.H(p.a4(m,q),n)}return!1},
aJ(a,b){A.dA(b,"count",t.S)
A.aU(b,"count")
return new A.eb(J.eU(this.a,b),this.b,this.$ti)},
a9(a,b){A.dA(b,"count",t.S)
A.aU(b,"count")
return new A.eb(J.dx(this.a,b),this.b+b,this.$ti)},
$iI:1}
A.y.prototype={
k(){if(++this.c>=0&&this.a.k())return!0
this.c=-2
return!1},
gn(){var s=this.c
return s>=0?new A.m(this.b+s,this.a.gn()):A.l(A.E())},
$ia1:1}
A.aO.prototype={
sl(a,b){throw A.e(A.aF("Cannot change the length of a fixed-length list"))},
j(a,b){A.aA(a).h("aO.E").a(b)
throw A.e(A.aF("Cannot add to a fixed-length list"))},
ca(a){throw A.e(A.aF("Cannot remove from a fixed-length list"))}}
A.bP.prototype={
m(a,b,c){A.j(this).h("bP.E").a(c)
throw A.e(A.aF("Cannot modify an unmodifiable list"))},
sl(a,b){throw A.e(A.aF("Cannot change the length of an unmodifiable list"))},
sD(a,b){A.j(this).h("bP.E").a(b)
throw A.e(A.aF("Cannot modify an unmodifiable list"))},
j(a,b){A.j(this).h("bP.E").a(b)
throw A.e(A.aF("Cannot add to an unmodifiable list"))},
ah(a,b){A.j(this).h("b(bP.E,bP.E)?").a(b)
throw A.e(A.aF("Cannot modify an unmodifiable list"))},
ca(a){throw A.e(A.aF("Cannot remove from an unmodifiable list"))},
N(a,b,c,d,e){A.j(this).h("i<bP.E>").a(d)
throw A.e(A.aF("Cannot modify an unmodifiable list"))},
a7(a,b,c,d){return this.N(0,b,c,d,0)}}
A.fp.prototype={}
A.bY.prototype={
gl(a){return J.L(this.a)},
a4(a,b){var s=this.a,r=J.X(s)
return r.a4(s,r.gl(s)-1-b)}}
A.hU.prototype={
gO(a){var s=this._hashCode
if(s!=null)return s
s=664597*B.b.gO(this.a)&536870911
this._hashCode=s
return s},
p(a){return'Symbol("'+A.EF(this)+'")'},
H(a,b){if(b==null)return!1
return b instanceof A.hU&&this.a===b.a}}
A.j1.prototype={}
A.m.prototype={$r:"+(1,2)",$s:1}
A.fC.prototype={$r:"+after,before(1,2)",$s:2}
A.iD.prototype={$r:"+at,n(1,2)",$s:3}
A.fD.prototype={$r:"+bytes,warnings(1,2)",$s:4}
A.eF.prototype={$r:"+column,line(1,2)",$s:5}
A.iE.prototype={$r:"+domains,senses(1,2)",$s:6}
A.fE.prototype={$r:"+form,lemma(1,2)",$s:8}
A.iF.prototype={$r:"+from,to(1,2)",$s:9}
A.iG.prototype={$r:"+ids,words(1,2)",$s:10}
A.fF.prototype={$r:"+links,text(1,2)",$s:11}
A.fG.prototype={$r:"+local,prefix(1,2)",$s:12}
A.fH.prototype={$r:"+pos,text(1,2)",$s:13}
A.dV.prototype={$r:"+source,target(1,2)",$s:14}
A.iH.prototype={$r:"+source,translation(1,2)",$s:15}
A.iI.prototype={$r:"+source,weight(1,2)",$s:16}
A.iJ.prototype={$r:"+text,words(1,2)",$s:17}
A.aD.prototype={$r:"+(1,2,3)",$s:18}
A.iK.prototype={$r:"+add,sources,text(1,2,3)",$s:19}
A.iL.prototype={$r:"+analysis,name,text(1,2,3)",$s:20}
A.cD.prototype={$r:"+end,layers,start(1,2,3)",$s:21}
A.iM.prototype={$r:"+from,letters,to(1,2,3)",$s:22}
A.fI.prototype={$r:"+name,shape,type(1,2,3)",$s:24}
A.iN.prototype={$r:"+score,source,target(1,2,3)",$s:25}
A.eG.prototype={$r:"+(1,2,3,4)",$s:26}
A.iO.prototype={$r:"+a,b,c,d(1,2,3,4)",$s:27}
A.iP.prototype={$r:"+map,pieces,scores,types(1,2,3,4)",$s:28}
A.iQ.prototype={$r:"+(1,2,3,4,5)",$s:29}
A.eH.prototype={$r:"+from,name,shape,to,type(1,2,3,4,5)",$s:30}
A.iR.prototype={$r:"+(1,2,3,4,5,6,7,8)",$s:31}
A.iS.prototype={$r:"+attended,down,forwarded,k,o,q,up,v(1,2,3,4,5,6,7,8)",$s:32}
A.f1.prototype={
dZ(a,b,c){var s=A.j(this)
return A.zu(this,s.c,s.y[1],b,c)},
gW(a){return this.gl(this)===0},
gad(a){return this.gl(this)!==0},
p(a){return A.xy(this)},
m(a,b,c){var s=A.j(this)
s.c.a(b)
s.y[1].a(c)
A.xm()},
aH(a,b){A.xm()},
gar(){return new A.M(this.p0(),A.j(this).h("M<am<1,2>>"))},
p0(){var s=this
return function(){var r=0,q=1,p=[],o,n,m,l,k
return function $async$gar(a,b,c){if(b===1){p.push(c)
r=q}for(;;)switch(r){case 0:o=s.gae(),o=o.gu(o),n=A.j(s),m=n.y[1],n=n.h("am<1,2>")
case 2:if(!o.k()){r=3
break}l=o.gn()
k=s.i(0,l)
r=4
return a.b=new A.am(l,k==null?m.a(k):k,n),1
case 4:r=2
break
case 3:return 0
case 1:return a.c=p.at(-1),3}}}},
jm(a,b,c,d){var s=A.w(c,d)
this.a_(0,new A.n6(this,A.j(this).t(c).t(d).h("am<1,2>(3,4)").a(b),s))
return s},
bW(a,b,c){var s=A.j(this)
s.c.a(a)
s.h("2(2)").a(b)
s.h("2()?").a(c)
A.xm()},
$iD:1}
A.n6.prototype={
$2(a,b){var s=A.j(this.a),r=this.b.$2(s.c.a(a),s.y[1].a(b))
this.c.m(0,r.a,r.b)},
$S(){return A.j(this.a).h("~(1,2)")}}
A.a8.prototype={
gl(a){return this.b.length},
ghS(){var s=this.$keys
if(s==null){s=Object.keys(this.a)
this.$keys=s}return s},
S(a){if(typeof a!="string")return!1
if("__proto__"===a)return!1
return this.a.hasOwnProperty(a)},
i(a,b){if(!this.S(b))return null
return this.b[this.a[b]]},
a_(a,b){var s,r,q,p
this.$ti.h("~(1,2)").a(b)
s=this.ghS()
r=this.b
for(q=s.length,p=0;p<q;++p)b.$2(s[p],r[p])},
gae(){return new A.eC(this.ghS(),this.$ti.h("eC<1>"))},
gbG(){return new A.eC(this.b,this.$ti.h("eC<2>"))}}
A.eC.prototype={
gl(a){return this.a.length},
gW(a){return 0===this.a.length},
gad(a){return 0!==this.a.length},
gu(a){var s=this.a
return new A.dq(s,s.length,this.$ti.h("dq<1>"))}}
A.dq.prototype={
gn(){var s=this.d
return s==null?this.$ti.c.a(s):s},
k(){var s=this,r=s.c
if(r>=s.b){s.d=null
return!1}s.d=s.a[r]
s.c=r+1
return!0},
$ia1:1}
A.b8.prototype={
bO(){var s=this,r=s.$map
if(r==null){r=new A.ei(s.$ti.h("ei<1,2>"))
A.Br(s.a,r)
s.$map=r}return r},
S(a){return this.bO().S(a)},
i(a,b){return this.bO().i(0,b)},
a_(a,b){this.$ti.h("~(1,2)").a(b)
this.bO().a_(0,b)},
gae(){var s=this.bO()
return new A.b2(s,A.j(s).h("b2<1>"))},
gbG(){var s=this.bO()
return new A.cs(s,A.j(s).h("cs<2>"))},
gl(a){return this.bO().a}}
A.f2.prototype={
j(a,b){A.j(this).c.a(b)
A.DA()}}
A.ah.prototype={
gl(a){return this.b},
gW(a){return this.b===0},
gad(a){return this.b!==0},
gu(a){var s,r=this,q=r.$keys
if(q==null){q=Object.keys(r.a)
r.$keys=q}s=q
return new A.dq(s,s.length,r.$ti.h("dq<1>"))},
q(a,b){if(typeof b!="string")return!1
if("__proto__"===b)return!1
return this.a.hasOwnProperty(b)}}
A.d3.prototype={
gl(a){return this.a.length},
gW(a){return this.a.length===0},
gad(a){return this.a.length!==0},
gu(a){var s=this.a
return new A.dq(s,s.length,this.$ti.h("dq<1>"))},
bO(){var s,r,q,p,o=this,n=o.$map
if(n==null){n=new A.ei(o.$ti.h("ei<1,1>"))
for(s=o.a,r=s.length,q=0;q<s.length;s.length===r||(0,A.o)(s),++q){p=s[q]
n.m(0,p,p)}o.$map=n}return n},
q(a,b){return this.bO().S(b)}}
A.jO.prototype={
H(a,b){if(b==null)return!1
return b instanceof A.dE&&this.a.H(0,b.a)&&A.yp(this)===A.yp(b)},
gO(a){return A.bt(this.a,A.yp(this),B.i,B.i)},
p(a){var s=B.a.T([A.du(this.$ti.c)],", ")
return this.a.p(0)+" with "+("<"+s+">")}}
A.dE.prototype={
$2(a,b){return this.a.$1$2(a,b,this.$ti.y[0])},
$S(){return A.J4(A.vu(this.a),this.$ti)}}
A.oY.prototype={
$0(){return B.m.pd(1000*this.a.now())},
$S:4}
A.hK.prototype={}
A.ql.prototype={
bs(a){var s,r,q=this,p=new RegExp(q.a).exec(a)
if(p==null)return null
s=Object.create(null)
r=q.b
if(r!==-1)s.arguments=p[r+1]
r=q.c
if(r!==-1)s.argumentsExpr=p[r+1]
r=q.d
if(r!==-1)s.expr=p[r+1]
r=q.e
if(r!==-1)s.method=p[r+1]
r=q.f
if(r!==-1)s.receiver=p[r+1]
return s}}
A.hF.prototype={
p(a){return"Null check operator used on a null value"}}
A.jS.prototype={
p(a){var s,r=this,q="NoSuchMethodError: method not found: '",p=r.b
if(p==null)return"NoSuchMethodError: "+r.a
s=r.c
if(s==null)return q+p+"' ("+r.a+")"
return q+p+"' on '"+s+"' ("+r.a+")"}}
A.kJ.prototype={
p(a){var s=this.a
return s.length===0?"Error":"Error: "+s}}
A.oG.prototype={
p(a){return"Throw of null ('"+(this.a===null?"null":"undefined")+"' from JavaScript)"}}
A.hd.prototype={}
A.iT.prototype={
p(a){var s,r=this.b
if(r!=null)return r
r=this.a
s=r!==null&&typeof r==="object"?r.stack:null
return this.b=s==null?"":s},
$ibz:1}
A.bC.prototype={
p(a){var s=this.constructor,r=s==null?null:s.name
return"Closure '"+A.BR(r==null?"unknown":r)+"'"},
$id2:1,
gqh(){return this},
$C:"$1",
$R:1,
$D:null}
A.jt.prototype={$C:"$0",$R:0}
A.ju.prototype={$C:"$2",$R:2}
A.kD.prototype={}
A.ky.prototype={
p(a){var s=this.$static_name
if(s==null)return"Closure of unknown static method"
return"Closure '"+A.BR(s)+"'"}}
A.eY.prototype={
H(a,b){if(b==null)return!1
if(this===b)return!0
if(!(b instanceof A.eY))return!1
return this.$_target===b.$_target&&this.a===b.a},
gO(a){return(A.e4(this.a)^A.fg(this.$_target))>>>0},
p(a){return"Closure '"+this.$_name+"' of "+("Instance of '"+A.km(this.a)+"'")}}
A.ku.prototype={
p(a){return"RuntimeError: "+this.a}}
A.bN.prototype={
gl(a){return this.a},
gW(a){return this.a===0},
gad(a){return this.a!==0},
gae(){return new A.b2(this,A.j(this).h("b2<1>"))},
gbG(){return new A.cs(this,A.j(this).h("cs<2>"))},
gar(){return new A.aG(this,A.j(this).h("aG<1,2>"))},
S(a){var s,r
if(typeof a=="string"){s=this.b
if(s==null)return!1
return s[a]!=null}else if(typeof a=="number"&&(a&0x3fffffff)===a){r=this.c
if(r==null)return!1
return r[a]!=null}else return this.jb(a)},
jb(a){var s=this.d
if(s==null)return!1
return this.c8(this.hG(s,a),a)>=0},
F(a,b){A.j(this).h("D<1,2>").a(b).a_(0,new A.nX(this))},
i(a,b){var s,r,q,p,o=null
if(typeof b=="string"){s=this.b
if(s==null)return o
r=s[b]
q=r==null?o:r.b
return q}else if(typeof b=="number"&&(b&0x3fffffff)===b){p=this.c
if(p==null)return o
r=p[b]
q=r==null?o:r.b
return q}else return this.jc(b)},
jc(a){var s,r,q=this.d
if(q==null)return null
s=this.hG(q,a)
r=this.c8(s,a)
if(r<0)return null
return s[r].b},
m(a,b,c){var s,r,q=this,p=A.j(q)
p.c.a(b)
p.y[1].a(c)
if(typeof b=="string"){s=q.b
q.h7(s==null?q.b=q.eN():s,b,c)}else if(typeof b=="number"&&(b&0x3fffffff)===b){r=q.c
q.h7(r==null?q.c=q.eN():r,b,c)}else q.je(b,c)},
je(a,b){var s,r,q,p,o=this,n=A.j(o)
n.c.a(a)
n.y[1].a(b)
s=o.d
if(s==null)s=o.d=o.eN()
r=o.cB(a)
q=s[r]
if(q==null)s[r]=[o.eO(a,b)]
else{p=o.c8(q,a)
if(p>=0)q[p].b=b
else q.push(o.eO(a,b))}},
aY(a,b){var s,r,q=this,p=A.j(q)
p.c.a(a)
p.h("2()").a(b)
if(q.S(a)){s=q.i(0,a)
return s==null?p.y[1].a(s):s}r=b.$0()
q.m(0,a,r)
return r},
aH(a,b){var s=this
if(typeof b=="string")return s.h5(s.b,b)
else if(typeof b=="number"&&(b&0x3fffffff)===b)return s.h5(s.c,b)
else return s.jd(b)},
jd(a){var s,r,q,p,o=this,n=o.d
if(n==null)return null
s=o.cB(a)
r=n[s]
q=o.c8(r,a)
if(q<0)return null
p=r.splice(q,1)[0]
o.h6(p)
if(r.length===0)delete n[s]
return p.b},
bi(a){var s=this
if(s.a>0){s.b=s.c=s.d=s.e=s.f=null
s.a=0
s.eM()}},
a_(a,b){var s,r,q=this
A.j(q).h("~(1,2)").a(b)
s=q.e
r=q.r
while(s!=null){b.$2(s.a,s.b)
if(r!==q.r)throw A.e(A.av(q))
s=s.c}},
h7(a,b,c){var s,r=A.j(this)
r.c.a(b)
r.y[1].a(c)
s=a[b]
if(s==null)a[b]=this.eO(b,c)
else s.b=c},
h5(a,b){var s
if(a==null)return null
s=a[b]
if(s==null)return null
this.h6(s)
delete a[b]
return s.b},
eM(){this.r=this.r+1&1073741823},
eO(a,b){var s=this,r=A.j(s),q=new A.oc(r.c.a(a),r.y[1].a(b))
if(s.e==null)s.e=s.f=q
else{r=s.f
r.toString
q.d=r
s.f=r.c=q}++s.a
s.eM()
return q},
h6(a){var s=this,r=a.d,q=a.c
if(r==null)s.e=q
else r.c=q
if(q==null)s.f=r
else q.d=r;--s.a
s.eM()},
cB(a){return J.bB(a)&1073741823},
hG(a,b){return a[this.cB(b)]},
c8(a,b){var s,r
if(a==null)return-1
s=a.length
for(r=0;r<s;++r)if(J.H(a[r].a,b))return r
return-1},
p(a){return A.xy(this)},
eN(){var s=Object.create(null)
s["<non-identifier-key>"]=s
delete s["<non-identifier-key>"]
return s},
$ik3:1}
A.nX.prototype={
$2(a,b){var s=this.a,r=A.j(s)
s.m(0,r.c.a(a),r.y[1].a(b))},
$S(){return A.j(this.a).h("~(1,2)")}}
A.oc.prototype={}
A.b2.prototype={
gl(a){return this.a.a},
gW(a){return this.a.a===0},
gu(a){var s=this.a
return new A.ej(s,s.r,s.e,this.$ti.h("ej<1>"))},
q(a,b){return this.a.S(b)}}
A.ej.prototype={
gn(){return this.d},
k(){var s,r=this,q=r.a
if(r.b!==q.r)throw A.e(A.av(q))
s=r.c
if(s==null){r.d=null
return!1}else{r.d=s.a
r.c=s.c
return!0}},
$ia1:1}
A.cs.prototype={
gl(a){return this.a.a},
gW(a){return this.a.a===0},
gu(a){var s=this.a
return new A.d9(s,s.r,s.e,this.$ti.h("d9<1>"))}}
A.d9.prototype={
gn(){return this.d},
k(){var s,r=this,q=r.a
if(r.b!==q.r)throw A.e(A.av(q))
s=r.c
if(s==null){r.d=null
return!1}else{r.d=s.b
r.c=s.c
return!0}},
$ia1:1}
A.aG.prototype={
gl(a){return this.a.a},
gW(a){return this.a.a===0},
gu(a){var s=this.a
return new A.d8(s,s.r,s.e,this.$ti.h("d8<1,2>"))}}
A.d8.prototype={
gn(){var s=this.d
s.toString
return s},
k(){var s,r=this,q=r.a
if(r.b!==q.r)throw A.e(A.av(q))
s=r.c
if(s==null){r.d=null
return!1}else{r.d=new A.am(s.a,s.b,r.$ti.h("am<1,2>"))
r.c=s.c
return!0}},
$ia1:1}
A.hn.prototype={
cB(a){return A.e4(a)&1073741823},
c8(a,b){var s,r,q
if(a==null)return-1
s=a.length
for(r=0;r<s;++r){q=a[r].a
if(q==null?b==null:q===b)return r}return-1}}
A.ei.prototype={
cB(a){return A.Ih(a)&1073741823},
c8(a,b){var s,r
if(a==null)return-1
s=a.length
for(r=0;r<s;++r)if(J.H(a[r].a,b))return r
return-1}}
A.wp.prototype={
$1(a){return this.a(a)},
$S:62}
A.wq.prototype={
$2(a,b){return this.a(a,b)},
$S:193}
A.wr.prototype={
$1(a){return this.a(A.n(a))},
$S:55}
A.ad.prototype={
p(a){return this.is(!1)},
is(a){var s,r,q,p,o,n=this.lO(),m=this.dF(),l=(a?"Record ":"")+"("
for(s=n.length,r="",q=0;q<s;++q,r=", "){l+=r
p=n[q]
if(typeof p=="string")l=l+p+": "
if(!(q<m.length))return A.a(m,q)
o=m[q]
l=a?l+A.zG(o):l+A.B(o)}l+=")"
return l.charCodeAt(0)==0?l:l},
lO(){var s,r=this.$s
while($.tN.length<=r)B.a.j($.tN,null)
s=$.tN[r]
if(s==null){s=this.ln()
B.a.m($.tN,r,s)}return s},
ln(){var s,r,q,p=this.$r,o=p.indexOf("("),n=p.substring(1,o),m=p.substring(o),l=m==="()"?0:m.replace(/[^,]/g,"").length+1,k=t.K,j=J.eh(l,k)
for(s=0;s<l;++s)j[s]=s
if(n!==""){r=n.split(",")
s=r.length
for(q=l;s>0;){--q;--s
B.a.m(j,q,r[s])}}return A.xx(j,k)}}
A.b3.prototype={
dF(){return[this.a,this.b]},
H(a,b){if(b==null)return!1
return b instanceof A.b3&&this.$s===b.$s&&J.H(this.a,b.a)&&J.H(this.b,b.b)},
gO(a){return A.bt(this.$s,this.a,this.b,B.i)}}
A.cg.prototype={
dF(){return[this.a,this.b,this.c]},
H(a,b){var s=this
if(b==null)return!1
return b instanceof A.cg&&s.$s===b.$s&&J.H(s.a,b.a)&&J.H(s.b,b.b)&&J.H(s.c,b.c)},
gO(a){var s=this
return A.bt(s.$s,s.a,s.b,s.c)}}
A.ch.prototype={
dF(){return this.a},
H(a,b){if(b==null)return!1
return b instanceof A.ch&&this.$s===b.$s&&A.Fm(this.a,b.a)},
gO(a){return A.bt(this.$s,A.zz(this.a),B.i,B.i)}}
A.d5.prototype={
p(a){return"RegExp/"+this.a+"/"+this.b.flags},
gi0(){var s=this,r=s.c
if(r!=null)return r
r=s.b
return s.c=A.xq(s.a,r.multiline,!r.ignoreCase,r.unicode,r.dotAll,"g")},
gmD(){var s=this,r=s.d
if(r!=null)return r
r=s.b
return s.d=A.xq(s.a,r.multiline,!r.ignoreCase,r.unicode,r.dotAll,"y")},
lo(){var s,r=this.a
if(!B.b.q(r,"("))return!1
s=this.b.unicode?"u":""
return new RegExp("(?:)|"+r,s).exec("").length>1},
aW(a){var s=this.b.exec(a)
if(s==null)return null
return new A.fB(s)},
ph(a){A.n(a)
return this.b.test(a)},
cY(a,b,c){var s=b.length
if(c>s)throw A.e(A.aH(c,0,s,null,null))
return new A.ln(this,b,c)},
am(a,b){return this.cY(0,b,0)},
hE(a,b){var s,r=this.gi0()
if(r==null)r=A.bJ(r)
r.lastIndex=b
s=r.exec(a)
if(s==null)return null
return new A.fB(s)},
lK(a,b){var s,r=this.gmD()
if(r==null)r=A.bJ(r)
r.lastIndex=b
s=r.exec(a)
if(s==null)return null
return new A.fB(s)},
jn(a,b,c){if(c<0||c>b.length)throw A.e(A.aH(c,0,b.length,null,null))
return this.lK(b,c)},
$ikj:1,
$ip6:1}
A.fB.prototype={
gcM(){return this.b.index},
gbS(){var s=this.b
return s.index+s[0].length},
dr(a){var s=this.b
if(!(a<s.length))return A.a(s,a)
return s[a]},
i(a,b){var s=this.b
if(!(b<s.length))return A.a(s,b)
return s[b]},
gfW(){return this.b.length-1},
$ibW:1,
$ihI:1}
A.ln.prototype={
gu(a){return new A.b_(this.a,this.b,this.c)}}
A.b_.prototype={
gn(){var s=this.d
return s==null?t.F.a(s):s},
k(){var s,r,q,p,o,n,m=this,l=m.b
if(l==null)return!1
s=m.c
r=l.length
if(s<=r){q=m.a
p=q.hE(l,s)
if(p!=null){m.d=p
o=p.gbS()
if(p.b.index===o){s=!1
if(q.b.unicode){q=m.c
n=q+1
if(n<r){if(!(q>=0&&q<r))return A.a(l,q)
q=l.charCodeAt(q)
if(q>=55296&&q<=56319){if(!(n>=0))return A.a(l,n)
s=l.charCodeAt(n)
s=s>=56320&&s<=57343}}}o=(s?o+1:o)+1}m.c=o
return!0}}m.b=m.d=null
return!1},
$ia1:1}
A.fn.prototype={
gbS(){return this.a+this.c.length},
i(a,b){if(b!==0)throw A.e(A.ko(b,null))
return this.c},
gfW(){return 0},
dr(a){if(a!==0)A.l(A.ko(a,null))
return this.c},
$ibW:1,
gcM(){return this.a}}
A.lJ.prototype={
gu(a){return new A.lK(this.a,this.b,this.c)},
gE(a){var s=this.b,r=this.a.indexOf(s,this.c)
if(r>=0)return new A.fn(r,s)
throw A.e(A.E())}}
A.lK.prototype={
k(){var s,r,q=this,p=q.c,o=q.b,n=o.length,m=q.a,l=m.length
if(p+n>l){q.d=null
return!1}s=m.indexOf(o,p)
if(s<0){q.c=l+1
q.d=null
return!1}r=s+n
q.d=new A.fn(s,o)
q.c=r===q.c?r+1:r
return!0},
gn(){var s=this.d
s.toString
return s},
$ia1:1}
A.rW.prototype={
ic(){var s=this.b
if(s===this)throw A.e(new A.dG("Local '' has not been initialized."))
return s}}
A.dI.prototype={
gji(a){return a.byteLength},
gaA(a){return B.i3},
dX(a,b,c){A.cF(a,b,c)
return c==null?new Uint8Array(a,b):new Uint8Array(a,b,c)},
iJ(a){return this.dX(a,0,null)},
iG(a,b,c){A.cF(a,b,c)
return c==null?new Int8Array(a,b):new Int8Array(a,b,c)},
iH(a,b,c){A.cF(a,b,c)
if(c==null)c=B.c.I(a.byteLength-b,2)
return new Uint16Array(a,b,c)},
iI(a,b,c){A.cF(a,b,c)
if(c==null)c=B.c.I(a.byteLength-b,4)
return new Uint32Array(a,b,c)},
dW(a,b,c){A.cF(a,b,c)
if(c==null)c=B.c.I(a.byteLength-b,4)
return new Float32Array(a,b,c)},
iF(a){return this.dW(a,0,null)},
dV(a,b,c){A.cF(a,b,c)
return c==null?new DataView(a,b):new DataView(a,b,c)},
iE(a){return this.dV(a,0,null)},
$iat:1,
$idI:1,
$ih5:1}
A.fe.prototype={$ife:1}
A.hB.prototype={
gA(a){if(((a.$flags|0)&2)!==0)return new A.lQ(a.buffer)
else return a.buffer},
mg(a,b,c,d){var s=A.aH(b,0,c,d,null)
throw A.e(s)},
he(a,b,c,d){if(b>>>0!==b||b>c)this.mg(a,b,c,d)}}
A.lQ.prototype={
gji(a){return this.a.byteLength},
dX(a,b,c){var s=A.E9(this.a,b,c)
s.$flags=3
return s},
iJ(a){return this.dX(0,0,null)},
iG(a,b,c){var s=A.E4(this.a,b,c)
s.$flags=3
return s},
iH(a,b,c){var s=A.E7(this.a,b,c)
s.$flags=3
return s},
iI(a,b,c){var s=A.E8(this.a,b,c)
s.$flags=3
return s},
dW(a,b,c){var s=A.zx(this.a,b,c)
s.$flags=3
return s},
iF(a){return this.dW(0,0,null)},
dV(a,b,c){var s=A.E2(this.a,b,c)
s.$flags=3
return s},
iE(a){return this.dV(0,0,null)},
$ih5:1}
A.ka.prototype={
gaA(a){return B.i4},
$iat:1,
$ixj:1}
A.bs.prototype={
gl(a){return a.length},
ij(a,b,c,d,e){var s,r,q=a.length
this.he(a,b,q,"start")
this.he(a,c,q,"end")
if(b>c)throw A.e(A.aH(b,0,c,null,null))
s=c-b
if(e<0)throw A.e(A.aY(e,null))
r=d.length
if(r-e<s)throw A.e(A.be("Not enough elements"))
if(e!==0||r!==s)d=d.subarray(e,e+s)
a.set(d,b)},
$ibr:1,
$ibU:1}
A.dJ.prototype={
i(a,b){A.ds(b,a,a.length)
return a[b]},
m(a,b,c){A.bm(c)
a.$flags&2&&A.f(a)
A.ds(b,a,a.length)
a[b]=c},
N(a,b,c,d,e){t.oJ.a(d)
a.$flags&2&&A.f(a,5)
if(t.Eg.b(d)){this.ij(a,b,c,d,e)
return}this.h3(a,b,c,d,e)},
a7(a,b,c,d){return this.N(a,b,c,d,0)},
$iI:1,
$ii:1,
$ih:1}
A.bX.prototype={
m(a,b,c){A.q(c)
a.$flags&2&&A.f(a)
A.ds(b,a,a.length)
a[b]=c},
N(a,b,c,d,e){t.uI.a(d)
a.$flags&2&&A.f(a,5)
if(t.eK.b(d)){this.ij(a,b,c,d,e)
return}this.h3(a,b,c,d,e)},
a7(a,b,c,d){return this.N(a,b,c,d,0)},
$iI:1,
$ii:1,
$ih:1}
A.hy.prototype={
gaA(a){return B.i5},
a8(a,b,c){return new Float32Array(a.subarray(b,A.cl(b,c,a.length)))},
$iat:1,
$iac:1}
A.hz.prototype={
gaA(a){return B.i6},
a8(a,b,c){return new Float64Array(a.subarray(b,A.cl(b,c,a.length)))},
$iat:1,
$if4:1}
A.kb.prototype={
gaA(a){return B.i7},
i(a,b){A.ds(b,a,a.length)
return a[b]},
a8(a,b,c){return new Int16Array(a.subarray(b,A.cl(b,c,a.length)))},
$iat:1,
$ihi:1}
A.hA.prototype={
gaA(a){return B.i8},
i(a,b){A.ds(b,a,a.length)
return a[b]},
a8(a,b,c){return new Int32Array(a.subarray(b,A.cl(b,c,a.length)))},
$iat:1,
$ief:1}
A.kc.prototype={
gaA(a){return B.i9},
i(a,b){A.ds(b,a,a.length)
return a[b]},
a8(a,b,c){return new Int8Array(a.subarray(b,A.cl(b,c,a.length)))},
$iat:1,
$inH:1}
A.hC.prototype={
gaA(a){return B.ib},
i(a,b){A.ds(b,a,a.length)
return a[b]},
a8(a,b,c){return new Uint16Array(a.subarray(b,A.cl(b,c,a.length)))},
$iat:1,
$iqn:1}
A.hD.prototype={
gaA(a){return B.ic},
i(a,b){A.ds(b,a,a.length)
return a[b]},
a8(a,b,c){return new Uint32Array(a.subarray(b,A.cl(b,c,a.length)))},
$iat:1,
$ikH:1}
A.hE.prototype={
gaA(a){return B.id},
gl(a){return a.length},
i(a,b){A.ds(b,a,a.length)
return a[b]},
a8(a,b,c){return new Uint8ClampedArray(a.subarray(b,A.cl(b,c,a.length)))},
$iat:1,
$iqo:1}
A.dK.prototype={
gaA(a){return B.ie},
gl(a){return a.length},
i(a,b){A.ds(b,a,a.length)
return a[b]},
a8(a,b,c){return new Uint8Array(a.subarray(b,A.cl(b,c,a.length)))},
$iat:1,
$idK:1,
$iax:1}
A.iz.prototype={}
A.iA.prototype={}
A.iB.prototype={}
A.iC.prototype={}
A.cx.prototype={
h(a){return A.iY(v.typeUniverse,this,a)},
t(a){return A.Ao(v.typeUniverse,this,a)}}
A.lw.prototype={}
A.lN.prototype={
p(a){return A.bK(this.a,null)}}
A.lv.prototype={
p(a){return this.a}}
A.fL.prototype={$ide:1}
A.rI.prototype={
$1(a){var s=this.a,r=s.a
s.a=null
r.$0()},
$S:29}
A.rH.prototype={
$1(a){var s,r
this.a.a=t.O.a(a)
s=this.b
r=this.c
s.firstChild?s.removeChild(r):s.appendChild(r)},
$S:77}
A.rJ.prototype={
$0(){this.a.$0()},
$S:22}
A.rK.prototype={
$0(){this.a.$0()},
$S:22}
A.tQ.prototype={
kZ(a,b){if(self.setTimeout!=null)self.setTimeout(A.fS(new A.tR(this,b),0),a)
else throw A.e(A.aF("`setTimeout()` not found."))}}
A.tR.prototype={
$0(){this.b.$0()},
$S:0}
A.lo.prototype={
cz(a){var s,r=this,q=r.$ti
q.h("1/?").a(a)
if(a==null)a=q.c.a(a)
if(!r.b)r.a.bM(a)
else{s=r.a
if(q.h("aw<1>").b(a))s.hd(a)
else s.cm(a)}},
e0(a,b){var s
if(b==null)b=A.jk(a)
s=this.a
if(this.b)s.bf(new A.aZ(a,b))
else s.cl(new A.aZ(a,b))}}
A.ue.prototype={
$1(a){return this.a.$2(0,a)},
$S:27}
A.uf.prototype={
$2(a,b){this.a.$2(1,new A.hd(a,t.l.a(b)))},
$S:105}
A.v1.prototype={
$2(a,b){this.a(A.q(a),b)},
$S:110}
A.uc.prototype={
$0(){var s=this.a,r=s.a,q=r.b
if((q&1)!==0?(r.gbz().e&4)!==0:(q&2)===0){s.b=!0
return}s=s.c!=null?2:0
this.b.$2(s,null)},
$S:0}
A.ud.prototype={
$1(a){var s=this.a.c!=null?2:0
this.b.$2(s,null)},
$S:29}
A.lq.prototype={
kV(a,b){this.a.sjs(new A.rP(this,a))}}
A.rP.prototype={
$0(){var s=$.V,r=this.b,q=new A.rQ(s,r),p=this.a,o=p.a
o.sjt(new A.rN(p,q))
o.sjq(new A.rO(p,s,r))
q.$0()},
$S:0}
A.rQ.prototype={
$0(){var s=this.a
s.c3(s,t.O.a(new A.rM(this.b)))},
$S:22}
A.rM.prototype={
$0(){this.a.$2(0,null)},
$S:0}
A.rN.prototype={
$0(){var s=this.a
if(s.b){s.b=!1
this.b.$0()}},
$S:0}
A.rO.prototype={
$0(){var s,r=this.a
if((r.a.b&4)===0){r.c=new A.U($.V,t._)
if(r.b){r.b=!1
s=this.b
s.c3(s,t.O.a(new A.rL(this.c)))}return r.c}},
$S:119}
A.rL.prototype={
$0(){this.a.$2(2,null)},
$S:0}
A.iq.prototype={
p(a){return"IterationMarker("+this.b+", "+A.B(this.a)+")"}}
A.W.prototype={
gn(){var s=this.b
return s==null?this.$ti.c.a(s):s},
nl(a,b){var s,r,q
a=A.q(a)
b=b
s=this.a
for(;;)try{r=s(this,a,b)
return r}catch(q){b=q
a=1}},
k(){var s,r,q,p,o=this,n=null,m=0
for(;;){s=o.d
if(s!=null)try{if(s.k()){o.b=s.gn()
return!0}else o.d=null}catch(r){n=r
m=1
o.d=null}q=o.nl(m,n)
if(1===q)return!0
if(0===q){o.b=null
p=o.e
if(p==null||p.length===0){o.a=A.Ai
return!1}if(0>=p.length)return A.a(p,-1)
o.a=p.pop()
m=0
n=null
continue}if(2===q){m=0
n=null
continue}if(3===q){n=o.c
o.c=null
p=o.e
if(p==null||p.length===0){o.b=null
o.a=A.Ai
throw n
return!1}if(0>=p.length)return A.a(p,-1)
o.a=p.pop()
m=1
continue}throw A.e(A.be("sync*"))}return!1},
aS(a){var s,r,q=this
if(a instanceof A.M){s=a.a()
r=q.e
if(r==null)r=q.e=[]
B.a.j(r,q.a)
q.a=s
return 2}else{q.d=J.x(a)
return 2}},
$ia1:1}
A.M.prototype={
gu(a){return new A.W(this.a(),this.$ti.h("W<1>"))}}
A.aZ.prototype={
p(a){return A.B(this.a)},
$iaC:1,
gcL(){return this.b}}
A.nd.prototype={
$0(){this.c.a(null)
this.b.dC(null)},
$S:0}
A.nf.prototype={
$2(a,b){var s,r,q=this
A.bJ(a)
t.l.a(b)
s=q.a
r=--s.b
if(s.a!=null){s.a=null
s.d=a
s.c=b
if(r===0||q.c)q.d.bf(new A.aZ(a,b))}else if(r===0&&!q.c){r=s.d
r.toString
s=s.c
s.toString
q.d.bf(new A.aZ(r,s))}},
$S:15}
A.ne.prototype={
$1(a){var s,r,q,p,o,n,m,l,k=this,j=k.d
j.a(a)
o=k.a
s=--o.b
r=o.a
if(r!=null){J.dw(r,k.b,a)
if(J.H(s,0)){q=A.d([],j.h("p<0>"))
for(o=r,n=o.length,m=0;m<o.length;o.length===n||(0,A.o)(o),++m){p=o[m]
l=p
if(l==null)l=j.a(l)
J.by(q,l)}k.c.cm(q)}}else if(J.H(s,0)&&!k.f){q=o.d
q.toString
o=o.c
o.toString
k.c.bf(new A.aZ(q,o))}},
$S(){return this.d.h("az(0)")}}
A.ie.prototype={
e0(a,b){var s
A.bJ(a)
t.hR.a(b)
s=this.a
if((s.a&30)!==0)throw A.e(A.be("Future already completed"))
s.cl(A.AL(a,b))},
d_(a){return this.e0(a,null)}}
A.cd.prototype={
cz(a){var s,r=this.$ti
r.h("1/?").a(a)
s=this.a
if((s.a&30)!==0)throw A.e(A.be("Future already completed"))
s.bM(r.h("1/").a(a))},
iP(){return this.cz(null)}}
A.dp.prototype={
pp(a){var s
if((this.c&15)!==6)return!0
s=this.b.b
return s.dK(s,t.bl.a(this.d),a.a,t.v,t.K)},
pf(a){var s,r=this,q=r.e,p=null,o=t.z,n=t.K,m=a.a,l=r.b.b
if(t.nW.b(q))p=l.ih(l,q,m,a.b,o,n,t.l)
else p=l.dK(l,t.h_.a(q),m,o,n)
try{o=r.$ti.h("2/").a(p)
return o}catch(s){if(t.bs.b(A.au(s))){if((r.c&1)!==0)throw A.e(A.aY("The error handler of Future.then must return a value of the returned future's type","onError"))
throw A.e(A.aY("The error handler of Future.catchError must return a value of the future's type","onError"))}else throw s}}}
A.U.prototype={
df(a,b,c){var s,r,q,p=this.$ti
p.t(c).h("1/(2)").a(a)
s=$.V
if(s===B.v){if(b!=null&&!t.nW.b(b)&&!t.h_.b(b))throw A.e(A.dz(b,"onError",u.c))}else{r=p.c
a=s.dH(s,c.h("@<0/>").t(r).h("1(2)").a(a),c.h("0/"),r)
if(b!=null)b=A.Hl(b,s)}q=new A.U(s,c.h("U<0>"))
r=b==null?1:3
this.dw(new A.dp(q,r,a,b,p.h("@<1>").t(c).h("dp<1,2>")))
return q},
fF(a,b){return this.df(a,null,b)},
ip(a,b,c){var s,r=this.$ti
r.t(c).h("1/(2)").a(a)
s=new A.U($.V,c.h("U<0>"))
this.dw(new A.dp(s,19,a,b,r.h("@<1>").t(c).h("dp<1,2>")))
return s},
cF(a){var s,r,q
t.pF.a(a)
s=this.$ti
r=$.V
q=new A.U(r,s)
if(r!==B.v)a=r.c2(r,a,t.z)
this.dw(new A.dp(q,8,a,null,s.h("dp<1,1>")))
return q},
no(a){this.a=this.a&1|16
this.c=a},
dB(a){this.a=a.a&30|this.a&1
this.c=a.c},
dw(a){var s,r=this,q=r.a
if(q<=3){a.a=t.f7.a(r.c)
r.c=a}else{if((q&4)!==0){s=t._.a(r.c)
if((s.a&24)===0){s.dw(a)
return}r.dB(s)}q=r.b
q.c3(q,new A.t7(r,a))}},
i9(a){var s,r,q,p,o,n,m=this,l={}
l.a=a
if(a==null)return
s=m.a
if(s<=3){r=t.f7.a(m.c)
m.c=a
if(r!=null){q=a.a
for(p=a;q!=null;p=q,q=o)o=q.a
p.a=r}}else{if((s&4)!==0){n=t._.a(m.c)
if((n.a&24)===0){n.i9(a)
return}m.dB(n)}l.a=m.dJ(a)
s=m.b
s.c3(s,new A.tb(l,m))}},
cS(){var s=t.f7.a(this.c)
this.c=null
return this.dJ(s)},
dJ(a){var s,r,q
for(s=a,r=null;s!=null;r=s,s=q){q=s.a
s.a=r}return r},
dC(a){var s,r=this,q=r.$ti
q.h("1/").a(a)
s=r.cS()
q.c.a(a)
r.a=8
r.c=a
A.eA(r,s)},
cm(a){var s,r=this
r.$ti.c.a(a)
s=r.cS()
r.a=8
r.c=a
A.eA(r,s)},
lm(a){var s=this.cS()
this.dB(a)
A.eA(this,s)},
bf(a){var s=this.cS()
this.no(a)
A.eA(this,s)},
ll(a,b){A.bJ(a)
t.l.a(b)
this.bf(new A.aZ(a,b))},
bM(a){var s=this.$ti
s.h("1/").a(a)
if(s.h("aw<1>").b(a)){this.hd(a)
return}this.h9(a)},
h9(a){var s,r=this
r.$ti.c.a(a)
r.a^=2
s=r.b
s.c3(s,new A.t9(r,a))},
hd(a){A.xT(this.$ti.h("aw<1>").a(a),this,!1)
return},
cl(a){var s
this.a^=2
s=this.b
s.c3(s,new A.t8(this,a))},
$iaw:1}
A.t7.prototype={
$0(){A.eA(this.a,this.b)},
$S:0}
A.tb.prototype={
$0(){A.eA(this.b,this.a.a)},
$S:0}
A.ta.prototype={
$0(){A.xT(this.a.a,this.b,!0)},
$S:0}
A.t9.prototype={
$0(){this.a.cm(this.b)},
$S:0}
A.t8.prototype={
$0(){this.a.bf(this.b)},
$S:0}
A.te.prototype={
$0(){var s,r,q,p,o,n,m,l,k=this,j=null
try{q=k.a.a
p=q.b.b
j=p.dL(p,t.pF.a(q.d),t.z)}catch(o){s=A.au(o)
r=A.bi(o)
if(k.c&&t.n.a(k.b.a.c).a===s){q=k.a
q.c=t.n.a(k.b.a.c)}else{q=s
p=r
if(p==null)p=A.jk(q)
n=k.a
n.c=new A.aZ(q,p)
q=n}q.b=!0
return}if(j instanceof A.U&&(j.a&24)!==0){if((j.a&16)!==0){q=k.a
q.c=t.n.a(j.c)
q.b=!0}return}if(j instanceof A.U){m=k.b.a
l=new A.U(m.b,m.$ti)
j.df(new A.tf(l,m),new A.tg(l),t.H)
q=k.a
q.c=l
q.b=!1}},
$S:0}
A.tf.prototype={
$1(a){this.a.lm(this.b)},
$S:29}
A.tg.prototype={
$2(a,b){A.bJ(a)
t.l.a(b)
this.a.bf(new A.aZ(a,b))},
$S:57}
A.td.prototype={
$0(){var s,r,q,p,o,n,m,l,k
try{q=this.a
p=q.a
o=p.$ti
n=o.c
m=n.a(this.b)
l=p.b.b
q.c=l.dK(l,o.h("2/(1)").a(p.d),m,o.h("2/"),n)}catch(k){s=A.au(k)
r=A.bi(k)
q=s
p=r
if(p==null)p=A.jk(q)
o=this.a
o.c=new A.aZ(q,p)
o.b=!0}},
$S:0}
A.tc.prototype={
$0(){var s,r,q,p,o,n,m,l=this
try{s=t.n.a(l.a.a.c)
p=l.b
if(p.a.pp(s)&&p.a.e!=null){p.c=p.a.pf(s)
p.b=!1}}catch(o){r=A.au(o)
q=A.bi(o)
p=t.n.a(l.a.a.c)
if(p.a===r){n=l.b
n.c=p
p=n}else{p=r
n=q
if(n==null)n=A.jk(p)
m=l.b
m.c=new A.aZ(p,n)
p=m}p.b=!0}},
$S:0}
A.lp.prototype={}
A.an.prototype={
a_(a,b){var s,r
A.j(this).h("~(an.T)").a(b)
s=new A.U($.V,t._)
r=this.aP(null,!0,new A.pF(s),s.ghn())
r.jr(new A.pG(this,b,r,s))
return s},
gl(a){var s={},r=new A.U($.V,t.AJ)
s.a=0
this.aP(new A.pH(s,this),!0,new A.pI(s,r),r.ghn())
return r}}
A.pF.prototype={
$0(){this.a.dC(null)},
$S:0}
A.pG.prototype={
$1(a){var s=this
A.Hu(new A.pD(s.b,A.j(s.a).h("an.T").a(a)),new A.pE(),A.G8(s.c,s.d),t.H)},
$S(){return A.j(this.a).h("~(an.T)")}}
A.pD.prototype={
$0(){return this.a.$1(this.b)},
$S:0}
A.pE.prototype={
$1(a){},
$S:70}
A.pH.prototype={
$1(a){A.j(this.b).h("an.T").a(a);++this.a.a},
$S(){return A.j(this.b).h("~(an.T)")}}
A.pI.prototype={
$0(){this.b.dC(this.a.a)},
$S:0}
A.et.prototype={
aP(a,b,c,d){return this.a.aP(A.j(this).h("~(et.T)?").a(a),b,t.Z.a(c),d)},
d4(a,b,c){return this.aP(a,null,b,c)}}
A.kA.prototype={}
A.eI.prototype={
gmU(){var s,r=this
if((r.b&8)===0)return A.j(r).h("c2<1>?").a(r.a)
s=A.j(r)
return s.h("c2<1>?").a(s.h("c3<1>").a(r.a).c)},
eA(){var s,r,q,p=this
if((p.b&8)===0){s=p.a
if(s==null)s=p.a=new A.c2(A.j(p).h("c2<1>"))
return A.j(p).h("c2<1>").a(s)}r=A.j(p)
q=r.h("c3<1>").a(p.a)
s=q.c
if(s==null)s=q.c=new A.c2(r.h("c2<1>"))
return r.h("c2<1>").a(s)},
gbz(){var s=this.a
if((this.b&8)!==0)s=t.t1.a(s).c
return A.j(this).h("ez<1>").a(s)},
bZ(){if((this.b&4)!==0)return new A.cy("Cannot add event after closing")
return new A.cy("Cannot add event while adding a stream")},
nI(a,b){var s,r,q,p,o,n=this,m=A.j(n)
m.h("an<1>").a(a)
s=n.b
if(s>=4)throw A.e(n.bZ())
if((s&2)!==0){m=new A.U($.V,t._)
m.bM(null)
return m}s=n.a
r=b===!0
q=new A.U($.V,t._)
p=m.h("~(1)").a(n.gl1())
o=r?A.EZ(n):n.gl4()
o=a.aP(p,r,n.glj(),o)
r=n.b
if((r&1)!==0?(n.gbz().e&4)!==0:(r&2)===0)o.d7()
n.a=new A.c3(s,q,o,m.h("c3<1>"))
n.b|=8
return q},
hD(){var s=this.c
if(s==null)s=this.c=(this.b&2)!==0?$.eR():new A.U($.V,t.rK)
return s},
aO(){var s=this,r=s.b
if((r&4)!==0)return s.hD()
if(r>=4)throw A.e(s.bZ())
s.hg()
return s.hD()},
hg(){var s=this.b|=4
if((s&1)!==0)this.dN()
else if((s&3)===0)this.eA().j(0,B.a8)},
bL(a){var s,r=this,q=A.j(r)
q.c.a(a)
s=r.b
if((s&1)!==0)r.dM(a)
else if((s&3)===0)r.eA().j(0,new A.dk(a,q.h("dk<1>")))},
bv(a,b){var s
A.bJ(a)
t.l.a(b)
s=this.b
if((s&1)!==0)this.dO(a,b)
else if((s&3)===0)this.eA().j(0,new A.fw(a,b))},
cO(){var s=this,r=A.j(s).h("c3<1>").a(s.a)
s.a=r.c
s.b&=4294967287
r.a.bM(null)},
il(a,b,c,d){var s,r,q,p,o,n,m,l,k,j=this,i=A.j(j)
i.h("~(1)?").a(a)
t.Z.a(c)
if((j.b&3)!==0)throw A.e(A.be("Stream has already been listened to."))
s=$.V
r=d?1:0
q=b!=null?32:0
p=A.xS(s,a,i.c)
o=A.Aa(s,b)
n=c==null?A.Bg():c
m=new A.ez(j,p,o,s.c2(s,t.O.a(n),t.H),s,r|q,i.h("ez<1>"))
l=j.gmU()
if(((j.b|=1)&8)!==0){k=i.h("c3<1>").a(j.a)
k.c=m
k.b.dd()}else j.a=m
m.np(l)
m.eI(new A.tP(j))
return m},
nd(a){var s,r,q,p,o,n,m,l,k=this,j=A.j(k)
j.h("es<1>").a(a)
s=null
if((k.b&8)!==0)s=j.h("c3<1>").a(k.a).b8()
k.a=null
k.b=k.b&4294967286|2
r=k.r
if(r!=null)if(s==null)try{q=r.$0()
if(q instanceof A.U)s=q}catch(n){p=A.au(n)
o=A.bi(n)
m=new A.U($.V,t.rK)
j=A.bJ(p)
l=t.l.a(o)
m.cl(new A.aZ(j,l))
s=m}else s=s.cF(r)
j=new A.tO(k)
if(s!=null)s=s.cF(j)
else j.$0()
return s},
sjs(a){this.d=t.Z.a(a)},
sjt(a){this.f=t.Z.a(a)},
sjq(a){this.r=t.Z.a(a)},
$ipC:1,
$ixY:1,
$idn:1,
$idm:1,
$ibd:1}
A.tP.prototype={
$0(){A.yf(this.a.d)},
$S:0}
A.tO.prototype={
$0(){var s=this.a.c
if(s!=null&&(s.a&30)===0)s.bM(null)},
$S:0}
A.ia.prototype={
dM(a){var s=A.j(this)
s.c.a(a)
this.gbz().ck(new A.dk(a,s.h("dk<1>")))},
dO(a,b){this.gbz().ck(new A.fw(a,b))},
dN(){this.gbz().ck(B.a8)}}
A.cO.prototype={}
A.dU.prototype={
gO(a){return(A.fg(this.a)^892482866)>>>0},
H(a,b){if(b==null)return!1
if(this===b)return!0
return b instanceof A.dU&&b.a===this.a}}
A.ez.prototype={
eQ(){return this.w.nd(this)},
cp(){var s=this.w,r=A.j(s)
r.h("es<1>").a(this)
if((s.b&8)!==0)r.h("c3<1>").a(s.a).b.d7()
A.yf(s.e)},
cq(){var s=this.w,r=A.j(s)
r.h("es<1>").a(this)
if((s.b&8)!==0)r.h("c3<1>").a(s.a).b.dd()
A.yf(s.f)}}
A.lm.prototype={
b8(){var s=this.b.b8()
return s.cF(new A.rF(this))}}
A.rG.prototype={
$2(a,b){var s=this.a
s.bv(A.bJ(a),t.l.a(b))
s.cO()},
$S:57}
A.rF.prototype={
$0(){this.a.a.bM(null)},
$S:22}
A.c3.prototype={}
A.bl.prototype={
np(a){var s=this
A.j(s).h("c2<bl.T>?").a(a)
if(a==null)return
s.r=a
if(a.c!=null){s.e=(s.e|128)>>>0
a.ds(s)}},
jr(a){var s=A.j(this)
this.a=A.xS(this.d,s.h("~(bl.T)?").a(a),s.h("bl.T"))},
d7(){var s,r,q=this,p=q.e
if((p&8)!==0)return
s=(p+256|4)>>>0
q.e=s
if(p<256){r=q.r
if(r!=null)if(r.a===1)r.a=3}if((p&4)===0&&(s&64)===0)q.eI(q.geR())},
dd(){var s=this,r=s.e
if((r&8)!==0)return
if(r>=256){r=s.e=r-256
if(r<256)if((r&128)!==0&&s.r.c!=null)s.r.ds(s)
else{r=(r&4294967291)>>>0
s.e=r
if((r&64)===0)s.eI(s.geS())}}},
b8(){var s=this,r=(s.e&4294967279)>>>0
s.e=r
if((r&8)===0)s.ev()
r=s.f
return r==null?$.eR():r},
ev(){var s,r=this,q=r.e=(r.e|8)>>>0
if((q&128)!==0){s=r.r
if(s.a===1)s.a=3}if((q&64)===0)r.r=null
r.f=r.eQ()},
bL(a){var s,r=this,q=A.j(r)
q.h("bl.T").a(a)
s=r.e
if((s&8)!==0)return
if(s<64)r.dM(a)
else r.ck(new A.dk(a,q.h("dk<bl.T>")))},
bv(a,b){var s
if(t.yt.b(a))A.xC(a,b)
s=this.e
if((s&8)!==0)return
if(s<64)this.dO(a,b)
else this.ck(new A.fw(a,b))},
cO(){var s=this,r=s.e
if((r&8)!==0)return
r=(r|2)>>>0
s.e=r
if(r<64)s.dN()
else s.ck(B.a8)},
cp(){},
cq(){},
eQ(){return null},
ck(a){var s,r=this,q=r.r
if(q==null)q=r.r=new A.c2(A.j(r).h("c2<bl.T>"))
q.j(0,a)
s=r.e
if((s&128)===0){s=(s|128)>>>0
r.e=s
if(s<256)q.ds(r)}},
dM(a){var s,r=this,q=A.j(r).h("bl.T")
q.a(a)
s=r.e
r.e=(s|64)>>>0
r.d.jF(r.a,a,q)
r.e=(r.e&4294967231)>>>0
r.ex((s&4)!==0)},
dO(a,b){var s,r=this,q=r.e,p=new A.rU(r,a,b)
if((q&1)!==0){r.e=(q|16)>>>0
r.ev()
s=r.f
if(s!=null&&s!==$.eR())s.cF(p)
else p.$0()}else{p.$0()
r.ex((q&4)!==0)}},
dN(){var s,r=this,q=new A.rT(r)
r.ev()
r.e=(r.e|16)>>>0
s=r.f
if(s!=null&&s!==$.eR())s.cF(q)
else q.$0()},
eI(a){var s,r=this
t.O.a(a)
s=r.e
r.e=(s|64)>>>0
a.$0()
r.e=(r.e&4294967231)>>>0
r.ex((s&4)!==0)},
ex(a){var s,r,q=this,p=q.e
if((p&128)!==0&&q.r.c==null){p=q.e=(p&4294967167)>>>0
s=!1
if((p&4)!==0)if(p<256){s=q.r
s=s==null?null:s.c==null
s=s!==!1}if(s){p=(p&4294967291)>>>0
q.e=p}}for(;;a=r){if((p&8)!==0){q.r=null
return}r=(p&4)!==0
if(a===r)break
q.e=(p^64)>>>0
if(r)q.cp()
else q.cq()
p=(q.e&4294967231)>>>0
q.e=p}if((p&128)!==0&&p<256)q.r.ds(q)},
$ies:1,
$idn:1,
$idm:1}
A.rU.prototype={
$0(){var s,r,q,p=this.a,o=p.e
if((o&8)!==0&&(o&16)===0)return
p.e=(o|64)>>>0
s=p.b
o=this.b
r=t.K
q=p.d
if(t.sp.b(s))q.pX(s,o,this.c,r,t.l)
else q.jF(t.eC.a(s),o,r)
p.e=(p.e&4294967231)>>>0},
$S:0}
A.rT.prototype={
$0(){var s=this.a,r=s.e
if((r&16)===0)return
s.e=(r|74)>>>0
s.d.fE(s.c)
s.e=(s.e&4294967231)>>>0},
$S:0}
A.iU.prototype={
aP(a,b,c,d){var s=this.$ti
s.h("~(1)?").a(a)
t.Z.a(c)
return this.a.il(s.h("~(1)?").a(a),d,c,b===!0)},
d4(a,b,c){return this.aP(a,null,b,c)}}
A.dl.prototype={
sd5(a){this.a=t.Ed.a(a)},
gd5(){return this.a}}
A.dk.prototype={
fu(a){this.$ti.h("dm<1>").a(a).dM(this.b)}}
A.fw.prototype={
fu(a){a.dO(this.b,this.c)}}
A.lt.prototype={
fu(a){a.dN()},
gd5(){return null},
sd5(a){throw A.e(A.be("No events after a done."))},
$idl:1}
A.c2.prototype={
ds(a){var s,r=this
r.$ti.h("dm<1>").a(a)
s=r.a
if(s===1)return
if(s>=1){r.a=1
return}A.wT(new A.tM(r,a))
r.a=1},
j(a,b){var s=this,r=s.c
if(r==null)s.b=s.c=b
else{r.sd5(b)
s.c=b}}}
A.tM.prototype={
$0(){var s,r,q,p=this.a,o=p.a
p.a=0
if(o===3)return
s=p.$ti.h("dm<1>").a(this.b)
r=p.b
q=r.gd5()
p.b=q
if(q==null)p.c=null
r.fu(s)},
$S:0}
A.fy.prototype={
jr(a){this.$ti.h("~(1)?").a(a)},
d7(){var s=this.a
if(s>=0)this.a=s+2},
dd(){var s=this,r=s.a-2
if(r<0)return
if(r===0){s.a=1
A.wT(s.gi1())}else s.a=r},
b8(){this.a=-1
this.c=null
return $.eR()},
mO(){var s,r=this,q=r.a-1
if(q===0){r.a=-1
s=r.c
if(s!=null){r.c=null
r.b.fE(s)}}else r.a=q},
$ies:1}
A.cj.prototype={
gn(){var s=this
if(s.c)return s.$ti.c.a(s.b)
return s.$ti.c.a(null)},
k(){var s,r=this,q=r.a
if(q!=null){if(r.c){s=new A.U($.V,t.r)
r.b=s
r.c=!1
q.dd()
return s}throw A.e(A.be("Already waiting for next."))}return r.mf()},
mf(){var s,r,q=this,p=q.b
if(p!=null){q.$ti.h("an<1>").a(p)
s=new A.U($.V,t.r)
q.b=s
r=p.aP(q.gmI(),!0,q.gmK(),q.gmM())
if(q.b!=null)q.a=r
return s}return $.C1()},
b8(){var s=this,r=s.a,q=s.b
s.b=null
if(r!=null){s.a=null
if(!s.c)t.r.a(q).bM(!1)
else s.c=!1
return r.b8()}return $.eR()},
mJ(a){var s,r,q=this
q.$ti.c.a(a)
if(q.a==null)return
s=t.r.a(q.b)
q.b=a
q.c=!0
s.dC(!0)
if(q.c){r=q.a
if(r!=null)r.d7()}},
mN(a,b){var s,r,q=this
A.bJ(a)
t.l.a(b)
s=q.a
r=t.r.a(q.b)
q.b=q.a=null
if(s!=null)r.bf(new A.aZ(a,b))
else r.cl(new A.aZ(a,b))},
mL(){var s=this,r=s.a,q=t.r.a(s.b)
s.b=s.a=null
if(r!=null)q.cm(!1)
else q.h9(!1)},
$iEB:1}
A.ij.prototype={
aP(a,b,c,d){var s,r=this.$ti
r.h("~(1)?").a(a)
t.Z.a(c)
s=$.V
r=new A.fy(s,r.h("fy<1>"))
A.wT(r.gi1())
if(c!=null)r.c=s.c2(s,t.O.a(c),t.H)
return r},
d4(a,b,c){return this.aP(a,null,b,c)}}
A.ix.prototype={
aP(a,b,c,d){var s,r=null,q=this.$ti
q.h("~(1)?").a(a)
t.Z.a(c)
s=new A.iy(r,r,r,r,q.h("iy<1>"))
s.sjs(new A.tt(this,s))
return s.il(a,d,c,b===!0)},
d4(a,b,c){return this.aP(a,null,b,c)}}
A.tt.prototype={
$0(){this.a.b.$1(this.b)},
$S:0}
A.iy.prototype={
oa(){var s=this,r=s.b
if((r&4)!==0)return
if(r>=4)throw A.e(s.bZ())
r|=4
s.b=r
if((r&1)!==0)s.gbz().cO()},
$ik9:1}
A.uk.prototype={
$0(){return this.a.bf(this.b)},
$S:0}
A.uj.prototype={
$2(a,b){t.l.a(b)
A.G7(this.a,this.b,new A.aZ(a,b))},
$S:15}
A.ik.prototype={
aP(a,b,c,d){var s,r,q,p,o,n,m=this.$ti
m.h("~(2)?").a(a)
t.Z.a(c)
s=$.V
r=b===!0?1:0
q=d!=null?32:0
p=A.xS(s,a,m.y[1])
o=A.Aa(s,d)
n=c==null?A.Bg():c
m=new A.fz(this,p,o,s.c2(s,t.O.a(n),t.H),s,r|q,m.h("fz<1,2>"))
m.x=this.a.d4(m.glX(),m.gm0(),m.gm2())
return m},
d4(a,b,c){return this.aP(a,null,b,c)}}
A.fz.prototype={
bL(a){this.$ti.y[1].a(a)
if((this.e&2)!==0)return
this.ko(a)},
bv(a,b){if((this.e&2)!==0)return
this.kp(a,b)},
cp(){var s=this.x
if(s!=null)s.d7()},
cq(){var s=this.x
if(s!=null)s.dd()},
eQ(){var s=this.x
if(s!=null){this.x=null
return s.b8()}return null},
lY(a){this.w.lZ(this.$ti.c.a(a),this)},
m3(a,b){var s
t.l.a(b)
s=a==null?A.bJ(a):a
this.w.$ti.h("dn<2>").a(this).bv(s,b)},
m1(){this.w.$ti.h("dn<2>").a(this).cO()}}
A.iw.prototype={
lZ(a,b){var s,r,q,p,o,n=this.$ti
n.c.a(a)
n.h("dn<2>").a(b)
s=null
try{s=this.b.$1(a)}catch(p){r=A.au(p)
q=A.bi(p)
n=r
o=q
A.uA(n,o)
b.bv(n,o)
return}b.bL(s)}}
A.rp.prototype={
fE(a){var s,r,q,p,o=this
t.O.a(a)
try{q=o.dL(o,a,t.H)
return q}catch(p){s=A.au(p)
r=A.bi(p)
o.c0(o,s,r)}},
jF(a,b,c){var s,r,q,p,o=this
c.h("~(0)").a(a)
c.a(b)
try{q=o.dK(o,a,b,t.H,c)
return q}catch(p){s=A.au(p)
r=A.bi(p)
o.c0(o,s,r)}},
pX(a,b,c,d,e){var s,r,q,p,o=this
d.h("@<0>").t(e).h("~(1,2)").a(a)
d.a(b)
e.a(c)
try{q=o.ih(o,a,b,c,t.H,d,e)
return q}catch(p){s=A.au(p)
r=A.bi(p)
o.c0(o,s,r)}},
iK(a,b){return new A.rr(this,this.c2(this,b.h("0()").a(a),b),b)},
o0(a){return new A.rq(this,this.c2(this,t.O.a(a),t.H))},
i(a,b){var s
while(!1){s=null.gqq(null).i(0,b)
return s}return null},
c0(a,b,c){var s,r,q,p,o,n,m,l
t.l.a(c)
s=null
if(s==null){A.Ht(b,c)
return}r=s.gfV()
q=r.gqj()
p=$.V
try{$.V=q
s.qp(r,r.geT(),a,b,c)
$.V=p}catch(m){o=A.au(m)
n=A.bi(m)
$.V=p
l=b===o?c:n
q.c0(r,o,l)}},
dL(a,b,c){var s,r,q
c.h("0()").a(b)
r=$.V
if(r===a)return b.$0()
s=r
$.V=a
try{r=b.$0()
return r}finally{$.V=s}q=null.gfV()
return null.qm(q,q.geT(),a,b,c)},
dK(a,b,c,d,e){var s,r,q
d.h("@<0>").t(e).h("1(2)").a(b)
e.a(c)
r=$.V
if(r===a)return b.$1(c)
s=r
$.V=a
try{r=b.$1(c)
return r}finally{$.V=s}q=null.gfV()
return null.qn(q,q.geT(),a,b,c,d,e)},
ih(a,b,c,d,e,f,g){var s,r,q
e.h("@<0>").t(f).t(g).h("1(2,3)").a(b)
f.a(c)
g.a(d)
r=$.V
if(r===a)return b.$2(c,d)
s=r
$.V=a
try{r=b.$2(c,d)
return r}finally{$.V=s}q=null.gfV()
return null.qo(q,q.geT(),a,b,c,d,e,f,g)},
c2(a,b,c){c.h("0()").a(b)
return b},
dH(a,b,c,d){c.h("@<0>").t(d).h("1(2)").a(b)
return b},
f_(a,b,c,d,e){c.h("@<0>").t(d).t(e).h("1(2,3)").a(b)
return b},
lJ(a,b,c){return null},
c3(a,b){A.ye(a,t.O.a(b))
return},
hr(a,b,c){t.O.a(c)
return A.zS(b,B.v!==a?a.iK(c,t.H):c)}}
A.rr.prototype={
$0(){var s=this.a
return s.dL(s,this.b,this.c)},
$S(){return this.c.h("0()")}}
A.rq.prototype={
$0(){return this.a.fE(this.b)},
$S:0}
A.uR.prototype={
$0(){A.xn(this.a,this.b)},
$S:0}
A.im.prototype={
gl(a){return this.a},
gW(a){return this.a===0},
gad(a){return this.a!==0},
gae(){return new A.eB(this,this.$ti.h("eB<1>"))},
gbG(){var s=this.$ti
return A.bV(new A.eB(this,s.h("eB<1>")),new A.tj(this),s.c,s.y[1])},
S(a){var s,r
if(typeof a=="string"&&a!=="__proto__"){s=this.b
return s==null?!1:s[a]!=null}else if(typeof a=="number"&&(a&1073741823)===a){r=this.c
return r==null?!1:r[a]!=null}else return this.lr(a)},
lr(a){var s=this.d
if(s==null)return!1
return this.bw(this.hl(s,a),a)>=0},
i(a,b){var s,r,q
if(typeof b=="string"&&b!=="__proto__"){s=this.b
r=s==null?null:A.xU(s,b)
return r}else if(typeof b=="number"&&(b&1073741823)===b){q=this.c
r=q==null?null:A.xU(q,b)
return r}else return this.lU(b)},
lU(a){var s,r,q=this.d
if(q==null)return null
s=this.hl(q,a)
r=this.bw(s,a)
return r<0?null:s[r+1]},
m(a,b,c){var s,r,q,p,o,n,m=this,l=m.$ti
l.c.a(b)
l.y[1].a(c)
if(typeof b=="string"&&b!=="__proto__"){s=m.b
m.hj(s==null?m.b=A.xV():s,b,c)}else if(typeof b=="number"&&(b&1073741823)===b){r=m.c
m.hj(r==null?m.c=A.xV():r,b,c)}else{q=m.d
if(q==null)q=m.d=A.xV()
p=A.e4(b)&1073741823
o=q[p]
if(o==null){A.xW(q,p,[b,c]);++m.a
m.e=null}else{n=m.bw(o,b)
if(n>=0)o[n+1]=c
else{o.push(b,c);++m.a
m.e=null}}}},
aH(a,b){var s=this
if(typeof b=="string"&&b!=="__proto__")return s.dI(s.b,b)
else if(typeof b=="number"&&(b&1073741823)===b)return s.dI(s.c,b)
else return s.f0(b)},
f0(a){var s,r,q,p,o=this,n=o.d
if(n==null)return null
s=A.e4(a)&1073741823
r=n[s]
q=o.bw(r,a)
if(q<0)return null;--o.a
o.e=null
p=r.splice(q,2)[1]
if(0===r.length)delete n[s]
return p},
a_(a,b){var s,r,q,p,o,n,m=this,l=m.$ti
l.h("~(1,2)").a(b)
s=m.hk()
for(r=s.length,q=l.c,l=l.y[1],p=0;p<r;++p){o=s[p]
q.a(o)
n=m.i(0,o)
b.$2(o,n==null?l.a(n):n)
if(s!==m.e)throw A.e(A.av(m))}},
hk(){var s,r,q,p,o,n,m,l,k,j,i=this,h=i.e
if(h!=null)return h
h=A.af(i.a,null,!1,t.z)
s=i.b
r=0
if(s!=null){q=Object.getOwnPropertyNames(s)
p=q.length
for(o=0;o<p;++o){h[r]=q[o];++r}}n=i.c
if(n!=null){q=Object.getOwnPropertyNames(n)
p=q.length
for(o=0;o<p;++o){h[r]=+q[o];++r}}m=i.d
if(m!=null){q=Object.getOwnPropertyNames(m)
p=q.length
for(o=0;o<p;++o){l=m[q[o]]
k=l.length
for(j=0;j<k;j+=2){h[r]=l[j];++r}}}return i.e=h},
hj(a,b,c){var s=this.$ti
s.c.a(b)
s.y[1].a(c)
if(a[b]==null){++this.a
this.e=null}A.xW(a,b,c)},
dI(a,b){var s
if(a!=null&&a[b]!=null){s=this.$ti.y[1].a(A.xU(a,b))
delete a[b];--this.a
this.e=null
return s}else return null},
hl(a,b){return a[A.e4(b)&1073741823]}}
A.tj.prototype={
$1(a){var s=this.a,r=s.$ti
s=s.i(0,r.c.a(a))
return s==null?r.y[1].a(s):s},
$S(){return this.a.$ti.h("2(1)")}}
A.ip.prototype={
bw(a,b){var s,r,q
if(a==null)return-1
s=a.length
for(r=0;r<s;r+=2){q=a[r]
if(q==null?b==null:q===b)return r}return-1}}
A.eB.prototype={
gl(a){return this.a.a},
gW(a){return this.a.a===0},
gad(a){return this.a.a!==0},
gu(a){var s=this.a
return new A.io(s,s.hk(),this.$ti.h("io<1>"))},
q(a,b){return this.a.S(b)}}
A.io.prototype={
gn(){var s=this.d
return s==null?this.$ti.c.a(s):s},
k(){var s=this,r=s.b,q=s.c,p=s.a
if(r!==p.e)throw A.e(A.av(p))
else if(q>=r.length){s.d=null
return!1}else{s.d=r[q]
s.c=q+1
return!0}},
$ia1:1}
A.ir.prototype={
i(a,b){if(!this.y.$1(b))return null
return this.kk(b)},
m(a,b,c){var s=this.$ti
this.km(s.c.a(b),s.y[1].a(c))},
S(a){if(!this.y.$1(a))return!1
return this.kj(a)},
aH(a,b){if(!this.y.$1(b))return null
return this.kl(b)},
cB(a){return this.x.$1(this.$ti.c.a(a))&1073741823},
c8(a,b){var s,r,q,p
if(a==null)return-1
s=a.length
for(r=this.$ti.c,q=this.w,p=0;p<s;++p)if(q.$2(r.a(a[p].a),r.a(b)))return p
return-1}}
A.tq.prototype={
$1(a){return this.a.b(a)},
$S:28}
A.cf.prototype={
gu(a){var s=this,r=new A.c1(s,s.r,A.j(s).h("c1<1>"))
r.c=s.e
return r},
gl(a){return this.a},
gW(a){return this.a===0},
gad(a){return this.a!==0},
q(a,b){var s,r
if(typeof b=="string"&&b!=="__proto__"){s=this.b
if(s==null)return!1
return t.Af.a(s[b])!=null}else if(typeof b=="number"&&(b&1073741823)===b){r=this.c
if(r==null)return!1
return t.Af.a(r[b])!=null}else return this.lq(b)},
lq(a){var s=this.d
if(s==null)return!1
return this.bw(s[this.dD(a)],a)>=0},
gE(a){var s=this.e
if(s==null)throw A.e(A.be("No elements"))
return A.j(this).c.a(s.a)},
gD(a){var s=this.f
if(s==null)throw A.e(A.be("No elements"))
return A.j(this).c.a(s.a)},
j(a,b){var s,r,q=this
A.j(q).c.a(b)
if(typeof b=="string"&&b!=="__proto__"){s=q.b
return q.hi(s==null?q.b=A.xX():s,b)}else if(typeof b=="number"&&(b&1073741823)===b){r=q.c
return q.hi(r==null?q.c=A.xX():r,b)}else return q.lk(b)},
lk(a){var s,r,q,p=this
A.j(p).c.a(a)
s=p.d
if(s==null)s=p.d=A.xX()
r=p.dD(a)
q=s[r]
if(q==null)s[r]=[p.ey(a)]
else{if(p.bw(q,a)>=0)return!1
q.push(p.ey(a))}return!0},
aH(a,b){if((b&1073741823)===b)return this.dI(this.c,b)
else return this.f0(b)},
f0(a){var s,r,q,p,o=this,n=o.d
if(n==null)return!1
s=o.dD(a)
r=n[s]
q=o.bw(r,a)
if(q<0)return!1
p=r.splice(q,1)[0]
if(0===r.length)delete n[s]
o.it(p)
return!0},
hi(a,b){A.j(this).c.a(b)
if(t.Af.a(a[b])!=null)return!1
a[b]=this.ey(b)
return!0},
dI(a,b){var s
if(a==null)return!1
s=t.Af.a(a[b])
if(s==null)return!1
this.it(s)
delete a[b]
return!0},
hm(){this.r=this.r+1&1073741823},
ey(a){var s,r=this,q=new A.lA(A.j(r).c.a(a))
if(r.e==null)r.e=r.f=q
else{s=r.f
s.toString
q.c=s
r.f=s.b=q}++r.a
r.hm()
return q},
it(a){var s=this,r=a.c,q=a.b
if(r==null)s.e=q
else r.b=q
if(q==null)s.f=r
else q.c=r;--s.a
s.hm()},
dD(a){return J.bB(a)&1073741823},
bw(a,b){var s,r
if(a==null)return-1
s=a.length
for(r=0;r<s;++r)if(J.H(a[r].a,b))return r
return-1},
$ixw:1}
A.is.prototype={
dD(a){return A.e4(a)&1073741823},
bw(a,b){var s,r,q
if(a==null)return-1
s=a.length
for(r=0;r<s;++r){q=a[r].a
if(q==null?b==null:q===b)return r}return-1}}
A.lA.prototype={}
A.c1.prototype={
gn(){var s=this.d
return s==null?this.$ti.c.a(s):s},
k(){var s=this,r=s.c,q=s.a
if(s.b!==q.r)throw A.e(A.av(q))
else if(r==null){s.d=null
return!1}else{s.d=s.$ti.h("1?").a(r.a)
s.c=r.b
return!0}},
$ia1:1}
A.dO.prototype={
c7(a,b){return new A.dO(J.aq(this.a,b),b.h("dO<0>"))},
gl(a){return J.L(this.a)},
i(a,b){return J.fY(this.a,b)}}
A.z.prototype={
gu(a){return new A.Q(a,this.gl(a),A.aA(a).h("Q<z.E>"))},
a4(a,b){return this.i(a,b)},
gW(a){return this.gl(a)===0},
gad(a){return!this.gW(a)},
gE(a){if(this.gl(a)===0)throw A.e(A.E())
return this.i(a,0)},
gD(a){if(this.gl(a)===0)throw A.e(A.E())
return this.i(a,this.gl(a)-1)},
sD(a,b){A.aA(a).h("z.E").a(b)
if(this.gl(a)===0)throw A.e(A.E())
this.m(a,this.gl(a)-1,b)},
gaw(a){if(this.gl(a)===0)throw A.e(A.E())
if(this.gl(a)>1)throw A.e(A.xp())
return this.i(a,0)},
q(a,b){var s,r=this.gl(a)
for(s=0;s<r;++s){if(J.H(this.i(a,s),b))return!0
if(r!==this.gl(a))throw A.e(A.av(a))}return!1},
bk(a,b){var s,r
A.aA(a).h("r(z.E)").a(b)
s=this.gl(a)
for(r=0;r<s;++r){if(!b.$1(this.i(a,r)))return!1
if(s!==this.gl(a))throw A.e(A.av(a))}return!0},
T(a,b){var s
if(this.gl(a)===0)return""
s=A.xH("",a,b)
return s.charCodeAt(0)==0?s:s},
bD(a){return this.T(a,"")},
ee(a,b){var s=A.aA(a)
return new A.a6(a,s.h("r(z.E)").a(b),s.h("a6<z.E>"))},
aX(a,b,c){var s=A.aA(a)
return new A.ai(a,s.t(c).h("1(z.E)").a(b),s.h("@<z.E>").t(c).h("ai<1,2>"))},
bF(a,b){var s,r,q,p=this
A.aA(a).h("z.E(z.E,z.E)").a(b)
s=p.gl(a)
if(s===0)throw A.e(A.E())
r=p.i(a,0)
for(q=1;q<s;++q){r=b.$2(r,p.i(a,q))
if(s!==p.gl(a))throw A.e(A.av(a))}return r},
ap(a,b,c,d){var s,r,q
d.a(b)
A.aA(a).t(d).h("1(1,z.E)").a(c)
s=this.gl(a)
for(r=b,q=0;q<s;++q){r=c.$2(r,this.i(a,q))
if(s!==this.gl(a))throw A.e(A.av(a))}return r},
a9(a,b){return A.aK(a,b,null,A.aA(a).h("z.E"))},
aJ(a,b){return A.aK(a,0,A.bQ(b,"count",t.S),A.aA(a).h("z.E"))},
aR(a,b){var s,r,q,p,o=this
if(o.gW(a)){s=A.aA(a).h("z.E")
return b?J.nK(0,s):J.nJ(0,s)}r=o.i(a,0)
q=A.af(o.gl(a),r,b,A.aA(a).h("z.E"))
for(p=1;p<o.gl(a);++p)B.a.m(q,p,o.i(a,p))
return q},
aF(a){return this.aR(a,!0)},
cb(a){var s,r=A.k5(A.aA(a).h("z.E"))
for(s=0;s<this.gl(a);++s)r.j(0,this.i(a,s))
return r},
j(a,b){var s
A.aA(a).h("z.E").a(b)
s=this.gl(a)
this.sl(a,s+1)
this.m(a,s,b)},
c7(a,b){return new A.bR(a,A.aA(a).h("@<z.E>").t(b).h("bR<1,2>"))},
ca(a){var s,r=this
if(r.gl(a)===0)throw A.e(A.E())
s=r.i(a,r.gl(a)-1)
r.sl(a,r.gl(a)-1)
return s},
ah(a,b){var s,r=A.aA(a)
r.h("b(z.E,z.E)?").a(b)
s=b==null?A.Id():b
A.kx(a,0,this.gl(a)-1,s,r.h("z.E"))},
a8(a,b,c){var s,r=this.gl(a)
if(c==null)c=r
A.bc(b,c,r)
s=A.T(this.dn(a,b,c),A.aA(a).h("z.E"))
return s},
dn(a,b,c){A.bc(b,c,this.gl(a))
return A.aK(a,b,c,A.aA(a).h("z.E"))},
R(a,b,c,d){var s,r,q=A.aA(a)
q.h("z.E?").a(d)
s=d==null?q.h("z.E").a(d):d
A.bc(b,c,this.gl(a))
for(r=b;r<c;++r)this.m(a,r,s)},
N(a,b,c,d,e){var s,r,q,p,o
A.aA(a).h("i<z.E>").a(d)
A.bc(b,c,this.gl(a))
s=c-b
if(s===0)return
A.aU(e,"skipCount")
if(t.j.b(d)){r=e
q=d}else{p=J.dx(d,e)
q=p.aR(p,!1)
r=0}p=J.X(q)
if(r+s>p.gl(q))throw A.e(A.zi())
if(r<b)for(o=s-1;o>=0;--o)this.m(a,b+o,p.i(q,r+o))
else for(o=0;o<s;++o)this.m(a,b+o,p.i(q,r+o))},
a7(a,b,c,d){return this.N(a,b,c,d,0)},
a6(a,b,c){var s,r
A.aA(a).h("i<z.E>").a(c)
if(t.j.b(c))this.a7(a,b,b+J.L(c),c)
else for(s=J.x(c);s.k();b=r){r=b+1
this.m(a,b,s.gn())}},
gec(a){return new A.bY(a,A.aA(a).h("bY<z.E>"))},
p(a){return A.nI(a,"[","]")},
$iI:1,
$ii:1,
$ih:1}
A.R.prototype={
dZ(a,b,c){var s=A.j(this)
return A.zu(this,s.h("R.K"),s.h("R.V"),b,c)},
a_(a,b){var s,r,q,p=A.j(this)
p.h("~(R.K,R.V)").a(b)
for(s=this.gae(),s=s.gu(s),p=p.h("R.V");s.k();){r=s.gn()
q=this.i(0,r)
b.$2(r,q==null?p.a(q):q)}},
bW(a,b,c){var s,r=this,q=A.j(r)
q.h("R.K").a(a)
q.h("R.V(R.V)").a(b)
q.h("R.V()?").a(c)
if(r.S(a)){s=r.i(0,a)
q=b.$1(s==null?q.h("R.V").a(s):s)
r.m(0,a,q)
return q}if(c!=null){q=c.$0()
r.m(0,a,q)
return q}throw A.e(A.dz(a,"key","Key not in map."))},
gar(){return this.gae().aX(0,new A.oe(this),A.j(this).h("am<R.K,R.V>"))},
jm(a,b,c,d){var s,r,q,p,o,n=A.j(this)
n.t(c).t(d).h("am<1,2>(R.K,R.V)").a(b)
s=A.w(c,d)
for(r=this.gae(),r=r.gu(r),n=n.h("R.V");r.k();){q=r.gn()
p=this.i(0,q)
o=b.$2(q,p==null?n.a(p):p)
s.m(0,o.a,o.b)}return s},
pG(a,b){var s,r,q,p,o,n=this,m=A.j(n)
m.h("r(R.K,R.V)").a(b)
s=A.d([],m.h("p<R.K>"))
for(r=n.gae(),r=r.gu(r),m=m.h("R.V");r.k();){q=r.gn()
p=n.i(0,q)
if(b.$2(q,p==null?m.a(p):p))B.a.j(s,q)}for(m=s.length,o=0;o<s.length;s.length===m||(0,A.o)(s),++o)n.aH(0,s[o])},
S(a){return this.gae().q(0,a)},
gl(a){var s=this.gae()
return s.gl(s)},
gW(a){var s=this.gae()
return s.gW(s)},
gad(a){var s=this.gae()
return s.gad(s)},
gbG(){return new A.iu(this,A.j(this).h("iu<R.K,R.V>"))},
p(a){return A.xy(this)},
$iD:1}
A.oe.prototype={
$1(a){var s=this.a,r=A.j(s)
r.h("R.K").a(a)
s=s.i(0,a)
if(s==null)s=r.h("R.V").a(s)
return new A.am(a,s,r.h("am<R.K,R.V>"))},
$S(){return A.j(this.a).h("am<R.K,R.V>(R.K)")}}
A.of.prototype={
$2(a,b){var s,r=this.a
if(!r.a)this.b.a+=", "
r.a=!1
r=this.b
s=A.B(a)
r.a=(r.a+=s)+": "
s=A.B(b)
r.a+=s},
$S:23}
A.iu.prototype={
gl(a){var s=this.a
return s.gl(s)},
gW(a){var s=this.a
return s.gW(s)},
gad(a){var s=this.a
return s.gad(s)},
gE(a){var s=this.a,r=s.gae()
r=s.i(0,r.gE(r))
return r==null?this.$ti.y[1].a(r):r},
gD(a){var s=this.a,r=s.gae()
r=s.i(0,r.gD(r))
return r==null?this.$ti.y[1].a(r):r},
gu(a){var s=this.a,r=s.gae()
return new A.iv(r.gu(r),s,this.$ti.h("iv<1,2>"))}}
A.iv.prototype={
k(){var s=this,r=s.a
if(r.k()){s.c=s.b.i(0,r.gn())
return!0}s.c=null
return!1},
gn(){var s=this.c
return s==null?this.$ti.y[1].a(s):s},
$ia1:1}
A.cN.prototype={
gW(a){return this.gl(this)===0},
gad(a){return this.gl(this)!==0},
F(a,b){var s
for(s=J.x(A.j(this).h("i<1>").a(b));s.k();)this.j(0,s.gn())},
aR(a,b){var s=A.j(this).c
if(b)s=A.T(this,s)
else{s=A.T(this,s)
s.$flags=1
s=s}return s},
aF(a){return this.aR(0,!0)},
aX(a,b,c){var s=A.j(this)
return new A.ec(this,s.t(c).h("1(2)").a(b),s.h("@<1>").t(c).h("ec<1,2>"))},
p(a){return A.nI(this,"{","}")},
T(a,b){var s,r,q=this.gu(this)
if(!q.k())return""
s=J.cH(q.gn())
if(!q.k())return s
if(b.length===0){r=s
do r+=A.B(q.gn())
while(q.k())}else{r=s
do r=r+b+A.B(q.gn())
while(q.k())}return r.charCodeAt(0)==0?r:r},
aN(a,b){var s
A.j(this).h("r(1)").a(b)
for(s=this.gu(this);s.k();)if(b.$1(s.gn()))return!0
return!1},
aJ(a,b){return A.xI(this,b,A.j(this).c)},
a9(a,b){return A.zN(this,b,A.j(this).c)},
gE(a){var s=this.gu(this)
if(!s.k())throw A.e(A.E())
return s.gn()},
gD(a){var s,r=this.gu(this)
if(!r.k())throw A.e(A.E())
do s=r.gn()
while(r.k())
return s},
bB(a,b,c){var s,r=A.j(this)
r.h("r(1)").a(b)
r.h("1()?").a(c)
for(r=this.gu(this);r.k();){s=r.gn()
if(b.$1(s))return s}if(c!=null)return c.$0()
throw A.e(A.E())},
a4(a,b){var s,r
A.aU(b,"index")
s=this.gu(this)
for(r=b;s.k();){if(r===0)return s.gn();--r}throw A.e(A.jL(b,b-r,this,null,"index"))},
$iI:1,
$ii:1,
$iaJ:1}
A.fJ.prototype={}
A.lx.prototype={
i(a,b){var s,r=this.b
if(r==null)return this.c.i(0,b)
else if(typeof b!="string")return null
else{s=r[b]
return typeof s=="undefined"?this.n1(b):s}},
gl(a){return this.b==null?this.c.a:this.cn().length},
gW(a){return this.gl(0)===0},
gad(a){return this.gl(0)>0},
gae(){if(this.b==null){var s=this.c
return new A.b2(s,A.j(s).h("b2<1>"))}return new A.ly(this)},
gbG(){var s,r=this
if(r.b==null){s=r.c
return new A.cs(s,A.j(s).h("cs<2>"))}return A.bV(r.cn(),new A.tm(r),t.N,t.z)},
m(a,b,c){var s,r,q=this
A.n(b)
if(q.b==null)q.c.m(0,b,c)
else if(q.S(b)){s=q.b
s[b]=c
r=q.a
if(r==null?s!=null:r!==s)r[b]=null}else q.iu().m(0,b,c)},
S(a){if(this.b==null)return this.c.S(a)
if(typeof a!="string")return!1
return Object.prototype.hasOwnProperty.call(this.a,a)},
aH(a,b){if(this.b!=null&&!this.S(b))return null
return this.iu().aH(0,b)},
a_(a,b){var s,r,q,p,o=this
t.iJ.a(b)
if(o.b==null)return o.c.a_(0,b)
s=o.cn()
for(r=0;r<s.length;++r){q=s[r]
p=o.b[q]
if(typeof p=="undefined"){p=A.ul(o.a[q])
o.b[q]=p}b.$2(q,p)
if(s!==o.c)throw A.e(A.av(o))}},
cn(){var s=t.jS.a(this.c)
if(s==null)s=this.c=A.d(Object.keys(this.a),t.s)
return s},
iu(){var s,r,q,p,o,n=this
if(n.b==null)return n.c
s=A.w(t.N,t.z)
r=n.cn()
for(q=0;p=r.length,q<p;++q){o=r[q]
s.m(0,o,n.i(0,o))}if(p===0)B.a.j(r,"")
else B.a.bi(r)
n.a=n.b=null
return n.c=s},
n1(a){var s
if(!Object.prototype.hasOwnProperty.call(this.a,a))return null
s=A.ul(this.a[a])
return this.b[a]=s}}
A.tm.prototype={
$1(a){return this.a.i(0,A.n(a))},
$S:55}
A.ly.prototype={
gl(a){return this.a.gl(0)},
a4(a,b){var s=this.a
if(s.b==null)s=s.gae().a4(0,b)
else{s=s.cn()
if(!(b>=0&&b<s.length))return A.a(s,b)
s=s[b]}return s},
gu(a){var s=this.a
if(s.b==null){s=s.gae()
s=s.gu(s)}else{s=s.cn()
s=new J.b0(s,s.length,A.J(s).h("b0<1>"))}return s},
q(a,b){return this.a.S(b)}}
A.tW.prototype={
$0(){var s,r
try{s=new TextDecoder("utf-8",{fatal:true})
return s}catch(r){}return null},
$S:73}
A.tV.prototype={
$0(){var s,r
try{s=new TextDecoder("utf-8",{fatal:false})
return s}catch(r){}return null},
$S:73}
A.jg.prototype={
bj(a){return B.a2.M(a)},
oh(a,b){t.L.a(a)
if(b===!0)return B.bO.M(a)
else return B.bN.M(a)}}
A.lP.prototype={
M(a){var s,r,q,p=a.length,o=A.bc(0,null,p),n=new Uint8Array(o)
for(s=~this.a,r=0;r<o;++r){if(!(r<p))return A.a(a,r)
q=a.charCodeAt(r)
if((q&s)!==0)throw A.e(A.dz(a,"string","Contains invalid characters."))
if(!(r<o))return A.a(n,r)
n[r]=q}return n}}
A.jh.prototype={}
A.lO.prototype={
M(a){var s,r,q,p,o
t.L.a(a)
s=a.length
r=A.bc(0,null,s)
for(q=~this.b,p=0;p<r;++p){if(!(p<s))return A.a(a,p)
o=a[p]
if((o&q)!==0){if(!this.a)throw A.e(A.O("Invalid value in input: "+o,null,null))
return this.ls(a,0,r)}}return A.bv(a,0,r)},
ls(a,b,c){var s,r,q,p,o
t.L.a(a)
for(s=~this.b,r=a.length,q=b,p="";q<c;++q){if(!(q<r))return A.a(a,q)
o=a[q]
p+=A.a7((o&s)!==0?65533:o)}return p.charCodeAt(0)==0?p:p}}
A.h3.prototype={}
A.jm.prototype={
ps(a3,a4,a5){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/",a1="Invalid base64 encoding length ",a2=a3.length
a5=A.bc(a4,a5,a2)
s=$.yD()
for(r=s.length,q=a4,p=q,o=null,n=-1,m=-1,l=0;q<a5;q=k){k=q+1
if(!(q<a2))return A.a(a3,q)
j=a3.charCodeAt(q)
if(j===37){i=k+2
if(i<=a5){if(!(k<a2))return A.a(a3,k)
h=A.vX(a3.charCodeAt(k))
g=k+1
if(!(g<a2))return A.a(a3,g)
f=A.vX(a3.charCodeAt(g))
e=h*16+f-(f&256)
if(e===37)e=-1
k=i}else e=-1}else e=j
if(0<=e&&e<=127){if(!(e>=0&&e<r))return A.a(s,e)
d=s[e]
if(d>=0){if(!(d<64))return A.a(a0,d)
e=a0.charCodeAt(d)
if(e===j)continue
j=e}else{if(d===-1){if(n<0){g=o==null?null:o.a.length
if(g==null)g=0
n=g+(q-p)
m=q}++l
if(j===61)continue}j=e}if(d!==-2){if(o==null){o=new A.as("")
g=o}else g=o
g.a+=B.b.v(a3,p,q)
c=A.a7(j)
g.a+=c
p=k
continue}}throw A.e(A.O("Invalid base64 data",a3,q))}if(o!=null){a2=B.b.v(a3,p,a5)
a2=o.a+=a2
r=a2.length
if(n>=0)A.z_(a3,m,a5,n,l,r)
else{b=B.c.B(r-1,4)+1
if(b===1)throw A.e(A.O(a1,a3,a5))
while(b<4){a2+="="
o.a=a2;++b}}a2=o.a
return B.b.bo(a3,a4,a5,a2.charCodeAt(0)==0?a2:a2)}a=a5-a4
if(n>=0)A.z_(a3,m,a5,n,l,a)
else{b=B.c.B(a,4)
if(b===1)throw A.e(A.O(a1,a3,a5))
if(b>1)a3=B.b.bo(a3,a5,a5,b===2?"==":"=")}return a3}}
A.jo.prototype={}
A.jn.prototype={
M(a){var s,r,q,p=A.bc(0,null,a.length)
if(0===p)return new Uint8Array(0)
s=new A.rR()
r=s.oi(a,0,p)
r.toString
q=s.a
if(q<-1)A.l(A.O("Missing padding character",a,p))
if(q>0)A.l(A.O("Invalid length, must be multiple of four",a,p))
s.a=-1
return r}}
A.rR.prototype={
oi(a,b,c){var s,r=this,q=r.a
if(q<0){r.a=A.A8(a,b,c,q)
return null}if(b===c)return new Uint8Array(0)
s=A.F4(a,b,c,q)
r.a=A.F6(a,b,c,s,0,r.a)
return s}}
A.jr.prototype={$ibd:1}
A.ic.prototype={
j(a,b){var s,r,q,p,o,n=this
t.uI.a(b)
s=n.b
r=n.c
q=J.X(b)
if(q.gl(b)>s.length-r){s=n.b
p=q.gl(b)+s.length-1
p|=B.c.K(p,1)
p|=p>>>2
p|=p>>>4
p|=p>>>8
o=new Uint8Array((((p|p>>>16)>>>0)+1)*2)
s=n.b
B.d.a7(o,0,s.length,s)
n.b=o}s=n.b
r=n.c
B.d.a7(s,r,r+q.gl(b),b)
n.c=n.c+q.gl(b)},
aO(){this.a.$1(B.d.a8(this.b,0,this.c))}}
A.cY.prototype={}
A.bj.prototype={}
A.ed.prototype={}
A.hp.prototype={
p(a){var s=A.jE(this.a)
return(this.b!=null?"Converting object to an encodable object failed:":"Converting object did not return an encodable object:")+" "+s}}
A.jU.prototype={
p(a){return"Cyclic error in JSON stringify"}}
A.jT.prototype={
ak(a,b){var s=A.H7(a,this.goy().a)
return s},
d3(a,b){var s=A.Fa(a,this.goY().b,null)
return s},
goY(){return B.cO},
goy(){return B.cN}}
A.jW.prototype={}
A.jV.prototype={}
A.to.prototype={
jW(a){var s,r,q,p,o,n,m=a.length
for(s=this.c,r=0,q=0;q<m;++q){p=a.charCodeAt(q)
if(p>92){if(p>=55296){o=p&64512
if(o===55296){n=q+1
n=!(n<m&&(a.charCodeAt(n)&64512)===56320)}else n=!1
if(!n)if(o===56320){o=q-1
o=!(o>=0&&(a.charCodeAt(o)&64512)===55296)}else o=!1
else o=!0
if(o){if(q>r)s.a+=B.b.v(a,r,q)
r=q+1
o=A.a7(92)
s.a+=o
o=A.a7(117)
s.a+=o
o=A.a7(100)
s.a+=o
o=p>>>8&15
o=A.a7(o<10?48+o:87+o)
s.a+=o
o=p>>>4&15
o=A.a7(o<10?48+o:87+o)
s.a+=o
o=p&15
o=A.a7(o<10?48+o:87+o)
s.a+=o}}continue}if(p<32){if(q>r)s.a+=B.b.v(a,r,q)
r=q+1
o=A.a7(92)
s.a+=o
switch(p){case 8:o=A.a7(98)
s.a+=o
break
case 9:o=A.a7(116)
s.a+=o
break
case 10:o=A.a7(110)
s.a+=o
break
case 12:o=A.a7(102)
s.a+=o
break
case 13:o=A.a7(114)
s.a+=o
break
default:o=A.a7(117)
s.a+=o
o=A.a7(48)
s.a=(s.a+=o)+o
o=p>>>4&15
o=A.a7(o<10?48+o:87+o)
s.a+=o
o=p&15
o=A.a7(o<10?48+o:87+o)
s.a+=o
break}}else if(p===34||p===92){if(q>r)s.a+=B.b.v(a,r,q)
r=q+1
o=A.a7(92)
s.a+=o
o=A.a7(p)
s.a+=o}}if(r===0)s.a+=a
else if(r<m)s.a+=B.b.v(a,r,m)},
ew(a){var s,r,q,p
for(s=this.a,r=s.length,q=0;q<r;++q){p=s[q]
if(a==null?p==null:a===p)throw A.e(new A.jU(a,null))}B.a.j(s,a)},
eg(a){var s,r,q,p,o=this
if(o.jV(a))return
o.ew(a)
try{s=o.b.$1(a)
if(!o.jV(s)){q=A.zo(a,null,o.gi3())
throw A.e(q)}q=o.a
if(0>=q.length)return A.a(q,-1)
q.pop()}catch(p){r=A.au(p)
q=A.zo(a,r,o.gi3())
throw A.e(q)}},
jV(a){var s,r,q=this
if(typeof a=="number"){if(!isFinite(a))return!1
q.c.a+=B.m.p(a)
return!0}else if(a===!0){q.c.a+="true"
return!0}else if(a===!1){q.c.a+="false"
return!0}else if(a==null){q.c.a+="null"
return!0}else if(typeof a=="string"){s=q.c
s.a+='"'
q.jW(a)
s.a+='"'
return!0}else if(t.j.b(a)){q.ew(a)
q.qe(a)
s=q.a
if(0>=s.length)return A.a(s,-1)
s.pop()
return!0}else if(t.G.b(a)){q.ew(a)
r=q.qf(a)
s=q.a
if(0>=s.length)return A.a(s,-1)
s.pop()
return r}else return!1},
qe(a){var s,r,q=this.c
q.a+="["
s=J.X(a)
if(s.gad(a)){this.eg(s.i(a,0))
for(r=1;r<s.gl(a);++r){q.a+=","
this.eg(s.i(a,r))}}q.a+="]"},
qf(a){var s,r,q,p,o,n,m=this,l={}
if(a.gW(a)){m.c.a+="{}"
return!0}s=a.gl(a)*2
r=A.af(s,null,!1,t.X)
q=l.a=0
l.b=!0
a.a_(0,new A.tp(l,r))
if(!l.b)return!1
p=m.c
p.a+="{"
for(o='"';q<s;q+=2,o=',"'){p.a+=o
m.jW(A.n(r[q]))
p.a+='":'
n=q+1
if(!(n<s))return A.a(r,n)
m.eg(r[n])}p.a+="}"
return!0}}
A.tp.prototype={
$2(a,b){var s,r
if(typeof a!="string")this.a.b=!1
s=this.b
r=this.a
B.a.m(s,r.a++,a)
B.a.m(s,r.a++,b)},
$S:23}
A.tn.prototype={
gi3(){var s=this.c.a
return s.charCodeAt(0)==0?s:s}}
A.jY.prototype={
bj(a){return B.cQ.M(a)},
a3(a){var s
t.L.a(a)
s=B.cP.M(a)
return s}}
A.k_.prototype={}
A.jZ.prototype={}
A.ob.prototype={
M(a){var s,r,q,p,o=A.d([],t.s),n=a.length
for(s=0,r=0,q=0;q<n;++q,r=p){p=a.charCodeAt(q)
if(p!==13){if(p!==10)continue
if(r===13){s=q+1
continue}}B.a.j(o,B.b.v(a,s,q))
s=q+1}if(s<n)B.a.j(o,B.b.v(a,s,n))
return o}}
A.kN.prototype={
iT(a,b){t.L.a(a)
return(b===!0?B.ig:B.bq).M(a)},
a3(a){return this.iT(a,null)},
bj(a){return B.l.M(a)}}
A.kO.prototype={
M(a){var s,r,q,p=a.length,o=A.bc(0,null,p)
if(o===0)return new Uint8Array(0)
s=new Uint8Array(o*3)
r=new A.tX(s)
if(r.lP(a,0,o)!==o){q=o-1
if(!(q>=0&&q<p))return A.a(a,q)
r.f9()}return B.d.a8(s,0,r.b)}}
A.tX.prototype={
f9(){var s,r=this,q=r.c,p=r.b,o=r.b=p+1
q.$flags&2&&A.f(q)
s=q.length
if(!(p<s))return A.a(q,p)
q[p]=239
p=r.b=o+1
if(!(o<s))return A.a(q,o)
q[o]=191
r.b=p+1
if(!(p<s))return A.a(q,p)
q[p]=189},
nC(a,b){var s,r,q,p,o,n=this
if((b&64512)===56320){s=65536+((a&1023)<<10)|b&1023
r=n.c
q=n.b
p=n.b=q+1
r.$flags&2&&A.f(r)
o=r.length
if(!(q<o))return A.a(r,q)
r[q]=s>>>18|240
q=n.b=p+1
if(!(p<o))return A.a(r,p)
r[p]=s>>>12&63|128
p=n.b=q+1
if(!(q<o))return A.a(r,q)
r[q]=s>>>6&63|128
n.b=p+1
if(!(p<o))return A.a(r,p)
r[p]=s&63|128
return!0}else{n.f9()
return!1}},
lP(a,b,c){var s,r,q,p,o,n,m,l,k=this
if(b!==c){s=c-1
if(!(s>=0&&s<a.length))return A.a(a,s)
s=(a.charCodeAt(s)&64512)===55296}else s=!1
if(s)--c
for(s=k.c,r=s.$flags|0,q=s.length,p=a.length,o=b;o<c;++o){if(!(o<p))return A.a(a,o)
n=a.charCodeAt(o)
if(n<=127){m=k.b
if(m>=q)break
k.b=m+1
r&2&&A.f(s)
s[m]=n}else{m=n&64512
if(m===55296){if(k.b+4>q)break
m=o+1
if(!(m<p))return A.a(a,m)
if(k.nC(n,a.charCodeAt(m)))o=m}else if(m===56320){if(k.b+3>q)break
k.f9()}else if(n<=2047){m=k.b
l=m+1
if(l>=q)break
k.b=l
r&2&&A.f(s)
if(!(m<q))return A.a(s,m)
s[m]=n>>>6|192
k.b=l+1
s[l]=n&63|128}else{m=k.b
if(m+2>=q)break
l=k.b=m+1
r&2&&A.f(s)
if(!(m<q))return A.a(s,m)
s[m]=n>>>12|224
m=k.b=l+1
if(!(l<q))return A.a(s,l)
s[l]=n>>>6&63|128
k.b=m+1
if(!(m<q))return A.a(s,m)
s[m]=n&63|128}}}return o}}
A.hZ.prototype={
M(a){return new A.dX(this.a).co(t.L.a(a),0,null,!0)}}
A.dX.prototype={
co(a,b,c,d){var s,r,q,p,o,n,m,l=this
t.L.a(a)
s=A.bc(b,c,J.L(a))
if(b===s)return""
if(a instanceof Uint8Array){r=a
q=r
p=0}else{q=A.FN(a,b,s)
s-=b
p=b
b=0}if(s-b>=15){o=l.a
n=A.FM(o,q,b,s)
if(n!=null){if(!o)return n
if(n.indexOf("\ufffd")<0)return n}}n=l.ez(q,b,s,!0)
o=l.b
if((o&1)!==0){m=A.FO(o)
l.b=0
throw A.e(A.O(m,a,p+l.c))}return n},
ez(a,b,c,d){var s,r,q=this
if(c-b>1000){s=B.c.I(b+c,2)
r=q.ez(a,b,s,!1)
if((q.b&1)!==0)return r
return r+q.ez(a,s,c,d)}return q.os(a,b,c,d)},
os(a,b,a0,a1){var s,r,q,p,o,n,m,l,k=this,j="AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAFFFFFFFFFFFFFFFFGGGGGGGGGGGGGGGGHHHHHHHHHHHHHHHHHHHHHHHHHHHIHHHJEEBBBBBBBBBBBBBBBBBBBBBBBBBBBBBBKCCCCCCCCCCCCDCLONNNMEEEEEEEEEEE",i=" \x000:XECCCCCN:lDb \x000:XECCCCCNvlDb \x000:XECCCCCN:lDb AAAAA\x00\x00\x00\x00\x00AAAAA00000AAAAA:::::AAAAAGG000AAAAA00KKKAAAAAG::::AAAAA:IIIIAAAAA000\x800AAAAA\x00\x00\x00\x00 AAAAA",h=65533,g=k.b,f=k.c,e=new A.as(""),d=b+1,c=a.length
if(!(b>=0&&b<c))return A.a(a,b)
s=a[b]
A:for(r=k.a;;){for(;;d=o){if(!(s>=0&&s<256))return A.a(j,s)
q=j.charCodeAt(s)&31
f=g<=32?s&61694>>>q:(s&63|f<<6)>>>0
p=g+q
if(!(p>=0&&p<144))return A.a(i,p)
g=i.charCodeAt(p)
if(g===0){p=A.a7(f)
e.a+=p
if(d===a0)break A
break}else if((g&1)!==0){if(r)switch(g){case 69:case 67:p=A.a7(h)
e.a+=p
break
case 65:p=A.a7(h)
e.a+=p;--d
break
default:p=A.a7(h)
e.a=(e.a+=p)+p
break}else{k.b=g
k.c=d-1
return""}g=0}if(d===a0)break A
o=d+1
if(!(d>=0&&d<c))return A.a(a,d)
s=a[d]}o=d+1
if(!(d>=0&&d<c))return A.a(a,d)
s=a[d]
if(s<128){for(;;){if(!(o<a0)){n=a0
break}m=o+1
if(!(o>=0&&o<c))return A.a(a,o)
s=a[o]
if(s>=128){n=m-1
o=m
break}o=m}if(n-d<20)for(l=d;l<n;++l){if(!(l<c))return A.a(a,l)
p=A.a7(a[l])
e.a+=p}else{p=A.bv(a,d,n)
e.a+=p}if(n===a0)break A
d=o}else d=o}if(a1&&g>32)if(r){c=A.a7(h)
e.a+=c}else{k.b=77
k.c=a0
return""}k.b=g
k.c=f
c=e.a
return c.charCodeAt(0)==0?c:c}}
A.n7.prototype={
$0(){var s=this
return A.l(A.aY("("+s.a+", "+s.b+", "+s.c+", "+s.d+", "+s.e+", "+s.f+", "+s.r+", "+s.w+")",null))},
$S:51}
A.e9.prototype={
H(a,b){var s
if(b==null)return!1
s=!1
if(b instanceof A.e9)if(this.a===b.a)s=this.b===b.b
return s},
gO(a){return A.bt(this.a,this.b,B.i,B.i)},
aj(a,b){var s
t.zG.a(b)
s=B.c.aj(this.a,b.a)
if(s!==0)return s
return B.c.aj(this.b,b.b)},
p(a){var s=this,r=A.DC(A.Em(s)),q=A.jy(A.Ek(s)),p=A.jy(A.Eg(s)),o=A.jy(A.Eh(s)),n=A.jy(A.Ej(s)),m=A.jy(A.El(s)),l=A.z9(A.Ei(s)),k=s.b,j=k===0?"":A.z9(k)
return r+"-"+q+"-"+p+" "+o+":"+n+":"+m+"."+l+j},
$ibS:1}
A.ea.prototype={
H(a,b){if(b==null)return!1
return b instanceof A.ea},
gO(a){return B.c.gO(0)},
aj(a,b){t.ya.a(b)
return 0},
p(a){return"0:00:00."+B.b.bE(B.c.p(0),6,"0")},
$ibS:1}
A.t5.prototype={
p(a){return this.b4()}}
A.aC.prototype={
gcL(){return A.Ef(this)}}
A.ji.prototype={
p(a){var s=this.a
if(s!=null)return"Assertion failed: "+A.jE(s)
return"Assertion failed"}}
A.de.prototype={}
A.co.prototype={
geC(){return"Invalid argument"+(!this.a?"(s)":"")},
geB(){return""},
p(a){var s=this,r=s.c,q=r==null?"":" ("+r+")",p=s.d,o=p==null?"":": "+A.B(p),n=s.geC()+q+o
if(!s.a)return n
return n+s.geB()+": "+A.jE(s.gfn())},
gfn(){return this.b}}
A.dM.prototype={
gfn(){return A.y7(this.b)},
geC(){return"RangeError"},
geB(){var s,r=this.e,q=this.f
if(r==null)s=q!=null?": Not less than or equal to "+A.B(q):""
else if(q==null)s=": Not greater than or equal to "+A.B(r)
else if(q>r)s=": Not in inclusive range "+A.B(r)+".."+A.B(q)
else s=q<r?": Valid value range is empty":": Only valid value is "+A.B(r)
return s}}
A.hh.prototype={
gfn(){return A.q(this.b)},
geC(){return"RangeError"},
geB(){if(A.q(this.b)<0)return": index must not be negative"
var s=this.f
if(s===0)return": no indices are valid"
return": index should be less than "+s},
$idM:1,
gl(a){return this.f}}
A.hY.prototype={
p(a){return"Unsupported operation: "+this.a}}
A.kI.prototype={
p(a){return"UnimplementedError: "+this.a}}
A.cy.prototype={
p(a){return"Bad state: "+this.a}}
A.jv.prototype={
p(a){var s=this.a
if(s==null)return"Concurrent modification during iteration."
return"Concurrent modification during iteration: "+A.jE(s)+"."}}
A.kf.prototype={
p(a){return"Out of Memory"},
gcL(){return null},
$iaC:1}
A.hT.prototype={
p(a){return"Stack Overflow"},
gcL(){return null},
$iaC:1}
A.t6.prototype={
p(a){return"Exception: "+this.a}}
A.K.prototype={
p(a){var s,r,q,p,o,n,m,l,k,j,i,h=this.a,g=""!==h?"FormatException: "+h:"FormatException",f=this.c,e=this.b
if(typeof e=="string"){if(f!=null)s=f<0||f>e.length
else s=!1
if(s)f=null
if(f==null){if(e.length>78)e=B.b.v(e,0,75)+"..."
return g+"\n"+e}for(r=e.length,q=1,p=0,o=!1,n=0;n<f;++n){if(!(n<r))return A.a(e,n)
m=e.charCodeAt(n)
if(m===10){if(p!==n||!o)++q
p=n+1
o=!1}else if(m===13){++q
p=n+1
o=!0}}g=q>1?g+(" (at line "+q+", character "+(f-p+1)+")\n"):g+(" (at character "+(f+1)+")\n")
for(n=f;n<r;++n){if(!(n>=0))return A.a(e,n)
m=e.charCodeAt(n)
if(m===10||m===13){r=n
break}}l=""
if(r-p>78){k="..."
if(f-p<75){j=p+75
i=p}else{if(r-f<75){i=r-75
j=r
k=""}else{i=f-36
j=f+36}l="..."}}else{j=r
i=p
k=""}return g+l+B.b.v(e,i,j)+k+"\n"+B.b.aB(" ",f-i+l.length)+"^\n"}else return f!=null?g+(" (at offset "+A.B(f)+")"):g},
gfp(){return this.a}}
A.i.prototype={
c7(a,b){return A.f0(this,A.j(this).h("i.E"),b)},
aX(a,b,c){var s=A.j(this)
return A.bV(this,s.t(c).h("1(i.E)").a(b),s.h("i.E"),c)},
ee(a,b){var s=A.j(this)
return new A.a6(this,s.h("r(i.E)").a(b),s.h("a6<i.E>"))},
q(a,b){var s
for(s=this.gu(this);s.k();)if(J.H(s.gn(),b))return!0
return!1},
a_(a,b){var s
A.j(this).h("~(i.E)").a(b)
for(s=this.gu(this);s.k();)b.$1(s.gn())},
bF(a,b){var s,r
A.j(this).h("i.E(i.E,i.E)").a(b)
s=this.gu(this)
if(!s.k())throw A.e(A.E())
r=s.gn()
while(s.k())r=b.$2(r,s.gn())
return r},
ap(a,b,c,d){var s,r
d.a(b)
A.j(this).t(d).h("1(1,i.E)").a(c)
for(s=this.gu(this),r=b;s.k();)r=c.$2(r,s.gn())
return r},
bk(a,b){var s
A.j(this).h("r(i.E)").a(b)
for(s=this.gu(this);s.k();)if(!b.$1(s.gn()))return!1
return!0},
T(a,b){var s,r,q=this.gu(this)
if(!q.k())return""
s=J.cH(q.gn())
if(!q.k())return s
if(b.length===0){r=s
do r+=J.cH(q.gn())
while(q.k())}else{r=s
do r=r+b+J.cH(q.gn())
while(q.k())}return r.charCodeAt(0)==0?r:r},
bD(a){return this.T(0,"")},
aN(a,b){var s
A.j(this).h("r(i.E)").a(b)
for(s=this.gu(this);s.k();)if(b.$1(s.gn()))return!0
return!1},
aR(a,b){var s=A.j(this).h("i.E")
if(b)s=A.T(this,s)
else{s=A.T(this,s)
s.$flags=1
s=s}return s},
aF(a){return this.aR(0,!0)},
cb(a){return A.hu(this,A.j(this).h("i.E"))},
gl(a){var s,r=this.gu(this)
for(s=0;r.k();)++s
return s},
gW(a){return!this.gu(this).k()},
gad(a){return!this.gW(this)},
aJ(a,b){return A.xI(this,b,A.j(this).h("i.E"))},
a9(a,b){return A.zN(this,b,A.j(this).h("i.E"))},
gE(a){var s=this.gu(this)
if(!s.k())throw A.e(A.E())
return s.gn()},
gD(a){var s,r=this.gu(this)
if(!r.k())throw A.e(A.E())
do s=r.gn()
while(r.k())
return s},
gaw(a){var s,r=this.gu(this)
if(!r.k())throw A.e(A.E())
s=r.gn()
if(r.k())throw A.e(A.xp())
return s},
bB(a,b,c){var s,r=A.j(this)
r.h("r(i.E)").a(b)
r.h("i.E()?").a(c)
for(r=this.gu(this);r.k();){s=r.gn()
if(b.$1(s))return s}if(c!=null)return c.$0()
throw A.e(A.E())},
e3(a,b){return this.bB(0,b,null)},
a4(a,b){var s,r
A.aU(b,"index")
s=this.gu(this)
for(r=b;s.k();){if(r===0)return s.gn();--r}throw A.e(A.jL(b,b-r,this,null,"index"))},
p(a){return A.DN(this,"(",")")}}
A.il.prototype={
a4(a,b){A.zh(b,this.a,this,null,null)
return this.b.$1(b)},
gl(a){return this.a}}
A.am.prototype={
p(a){return"MapEntry("+A.B(this.a)+": "+A.B(this.b)+")"}}
A.az.prototype={
gO(a){return A.A.prototype.gO.call(this,0)},
p(a){return"null"}}
A.A.prototype={$iA:1,
H(a,b){return this===b},
gO(a){return A.fg(this)},
p(a){return"Instance of '"+A.km(this)+"'"},
gaA(a){return A.e3(this)},
toString(){return this.p(this)}}
A.lM.prototype={
p(a){return""},
$ibz:1}
A.kz.prototype={
giY(){var s,r=this.b
if(r==null)r=$.kn.$0()
s=r-this.a
if($.x5()===1000)return s
return B.c.I(s,1000)},
fZ(){var s=this,r=s.b
if(r!=null){s.a=s.a+($.kn.$0()-r)
s.b=null}},
b_(){var s=this.b
this.a=s==null?$.kn.$0():s}}
A.aI.prototype={
gu(a){return new A.fi(this.a)},
gD(a){var s,r,q,p=this.a,o=p.length
if(o===0)throw A.e(A.be("No elements."))
s=o-1
if(!(s>=0))return A.a(p,s)
r=p.charCodeAt(s)
if((r&64512)===56320&&o>1){s=o-2
if(!(s>=0))return A.a(p,s)
q=p.charCodeAt(s)
if((q&64512)===55296)return A.AF(q,r)}return r}}
A.fi.prototype={
gn(){return this.d},
k(){var s,r,q,p=this,o=p.b=p.c,n=p.a,m=n.length
if(o===m){p.d=-1
return!1}if(!(o<m))return A.a(n,o)
s=n.charCodeAt(o)
r=o+1
if((s&64512)===55296&&r<m){if(!(r<m))return A.a(n,r)
q=n.charCodeAt(r)
if((q&64512)===56320){p.c=r+1
p.d=A.AF(s,q)
return!0}}p.c=r
p.d=s
return!0},
$ia1:1}
A.as.prototype={
gl(a){return this.a.length},
cG(a){var s=A.B(a)
this.a+=s},
p(a){var s=this.a
return s.charCodeAt(0)==0?s:s},
$iED:1}
A.qq.prototype={
$2(a,b){throw A.e(A.O("Illegal IPv6 address, "+a,this.a,b))},
$S:208}
A.iZ.prototype={
ghq(){var s,r,q,p,o=this,n=o.w
if(n===$){s=o.a
r=s.length!==0?s+":":""
q=o.c
p=q==null
if(!p||s==="file"){s=r+"//"
r=o.b
if(r.length!==0)s=s+r+"@"
if(!p)s+=q
r=o.d
if(r!=null)s=s+":"+A.B(r)}else s=r
s+=o.e
r=o.f
if(r!=null)s=s+"?"+r
r=o.r
if(r!=null)s=s+"#"+r
n=o.w=s.charCodeAt(0)==0?s:s}return n},
gjw(){var s,r,q,p=this,o=p.x
if(o===$){s=p.e
r=s.length
if(r!==0){if(0>=r)return A.a(s,0)
r=s.charCodeAt(0)===47}else r=!1
if(r)s=B.b.L(s,1)
q=s.length===0?B.t:A.xx(new A.ai(A.d(s.split("/"),t.s),t.cz.a(A.Im()),t.nf),t.N)
p.x!==$&&A.bp()
o=p.x=q}return o},
gO(a){var s,r=this,q=r.y
if(q===$){s=B.b.gO(r.ghq())
r.y!==$&&A.bp()
r.y=s
q=s}return q},
gfJ(){return this.b},
ge6(){var s=this.c
if(s==null)return""
if(B.b.J(s,"[")&&!B.b.aa(s,"v",1))return B.b.v(s,1,s.length-1)
return s},
gd8(){var s=this.d
return s==null?A.Ap(this.a):s},
gd9(){var s=this.f
return s==null?"":s},
ge4(){var s=this.r
return s==null?"":s},
pk(a){var s=this.a
if(a.length!==s.length)return!1
return A.G9(a,s,0)>=0},
jB(a){var s,r,q,p,o,n,m,l,k=this,j=k.a
if(a!=null){a=A.y2(a,0,a.length)
s=a!==j}else{a=j
s=!1}r=a==="file"
q=k.b
p=k.d
if(s)p=A.y1(p,a)
o=k.c
if(!(o!=null))o=q.length!==0||p!=null||r?"":null
n=k.e
if(!r)m=o!=null&&n.length!==0
else m=!0
if(m&&!B.b.J(n,"/"))n="/"+n
l=n
return A.lR(a,q,o,p,l,k.f,k.r)},
i_(a,b){var s,r,q,p,o,n,m,l,k
for(s=0,r=0;B.b.aa(b,"../",r);){r+=3;++s}q=B.b.jg(a,"/")
p=a.length
for(;;){if(!(q>0&&s>0))break
o=B.b.jh(a,"/",q-1)
if(o<0)break
n=q-o
m=n!==2
l=!1
if(!m||n===3){k=o+1
if(!(k<p))return A.a(a,k)
if(a.charCodeAt(k)===46)if(m){m=o+2
if(!(m<p))return A.a(a,m)
m=a.charCodeAt(m)===46}else m=!0
else m=l}else m=l
if(m)break;--s
q=o}return B.b.bo(a,q+1,null,B.b.L(b,r-3*s))},
jC(a){return this.dc(A.aP(a))},
dc(a){var s,r,q,p,o,n,m,l,k,j,i,h=this
if(a.gcI().length!==0)return a
else{s=h.a
if(a.gfk()){r=a.jB(s)
return r}else{q=h.b
p=h.c
o=h.d
n=h.e
if(a.gj3())m=a.ge5()?a.gd9():h.f
else{l=A.FJ(h,n)
if(l>0){k=B.b.v(n,0,l)
n=a.gfj()?k+A.fN(a.gbn()):k+A.fN(h.i_(B.b.L(n,k.length),a.gbn()))}else if(a.gfj())n=A.fN(a.gbn())
else if(n.length===0)if(p==null)n=s.length===0?a.gbn():A.fN(a.gbn())
else n=A.fN("/"+a.gbn())
else{j=h.i_(n,a.gbn())
r=s.length===0
if(!r||p!=null||B.b.J(n,"/"))n=A.fN(j)
else n=A.Au(j,!r||p!=null)}m=a.ge5()?a.gd9():null}}}i=a.gfl()?a.ge4():null
return A.lR(s,q,p,o,n,m,i)},
gfk(){return this.c!=null},
ge5(){return this.f!=null},
gfl(){return this.r!=null},
gj3(){return this.e.length===0},
gfj(){return B.b.J(this.e,"/")},
p(a){return this.ghq()},
H(a,b){var s,r,q,p=this
if(b==null)return!1
if(p===b)return!0
s=!1
if(t.eP.b(b))if(p.a===b.gcI())if(p.c!=null===b.gfk())if(p.b===b.gfJ())if(p.ge6()===b.ge6())if(p.gd8()===b.gd8())if(p.e===b.gbn()){r=p.f
q=r==null
if(!q===b.ge5()){if(q)r=""
if(r===b.gd9()){r=p.r
q=r==null
if(!q===b.gfl()){s=q?"":r
s=s===b.ge4()}}}}return s},
$idP:1,
gcI(){return this.a},
gbn(){return this.e}}
A.qp.prototype={
gjP(){var s,r,q,p,o=this,n=null,m=o.c
if(m==null){m=o.b
if(0>=m.length)return A.a(m,0)
s=o.a
m=m[0]+1
r=B.b.b9(s,"?",m)
q=s.length
if(r>=0){p=A.j_(s,r+1,q,256,!1,!1)
q=r}else p=n
m=o.c=new A.ls("data","",n,n,A.j_(s,m,q,128,!1,!1),p,n)}return m},
p(a){var s,r=this.b
if(0>=r.length)return A.a(r,0)
s=this.a
return r[0]===-1?"data:"+s:s}}
A.ci.prototype={
gfk(){return this.c>0},
gfm(){return this.c>0&&this.d+1<this.e},
ge5(){return this.f<this.r},
gfl(){return this.r<this.a.length},
gfj(){return B.b.aa(this.a,"/",this.e)},
gj3(){return this.e===this.f},
gcI(){var s=this.w
return s==null?this.w=this.lp():s},
lp(){var s,r=this,q=r.b
if(q<=0)return""
s=q===4
if(s&&B.b.J(r.a,"http"))return"http"
if(q===5&&B.b.J(r.a,"https"))return"https"
if(s&&B.b.J(r.a,"file"))return"file"
if(q===7&&B.b.J(r.a,"package"))return"package"
return B.b.v(r.a,0,q)},
gfJ(){var s=this.c,r=this.b+3
return s>r?B.b.v(this.a,r,s-1):""},
ge6(){var s=this.c
return s>0?B.b.v(this.a,s,this.d):""},
gd8(){var s,r=this
if(r.gfm())return A.cm(B.b.v(r.a,r.d+1,r.e),null)
s=r.b
if(s===4&&B.b.J(r.a,"http"))return 80
if(s===5&&B.b.J(r.a,"https"))return 443
return 0},
gbn(){return B.b.v(this.a,this.e,this.f)},
gd9(){var s=this.f,r=this.r
return s<r?B.b.v(this.a,s+1,r):""},
ge4(){var s=this.r,r=this.a
return s<r.length?B.b.L(r,s+1):""},
gjw(){var s,r,q,p=this.e,o=this.f,n=this.a
if(B.b.aa(n,"/",p))++p
if(p===o)return B.t
s=A.d([],t.s)
for(r=n.length,q=p;q<o;++q){if(!(q>=0&&q<r))return A.a(n,q)
if(n.charCodeAt(q)===47){B.a.j(s,B.b.v(n,p,q))
p=q+1}}B.a.j(s,B.b.v(n,p,o))
return A.xx(s,t.N)},
hQ(a){var s=this.d+1
return s+a.length===this.e&&B.b.aa(this.a,a,s)},
pF(){var s=this,r=s.r,q=s.a
if(r>=q.length)return s
return new A.ci(B.b.v(q,0,r),s.b,s.c,s.d,s.e,s.f,r,s.w)},
jB(a){var s,r,q,p,o,n,m,l,k,j,i,h=this,g=null
if(a!=null){a=A.y2(a,0,a.length)
s=!(h.b===a.length&&B.b.J(h.a,a))}else{a=h.gcI()
s=!1}r=a==="file"
q=h.c
p=q>0?B.b.v(h.a,h.b+3,q):""
o=h.gfm()?h.gd8():g
if(s)o=A.y1(o,a)
q=h.c
if(q>0)n=B.b.v(h.a,q,h.d)
else n=p.length!==0||o!=null||r?"":g
q=h.a
m=h.f
l=B.b.v(q,h.e,m)
if(!r)k=n!=null&&l.length!==0
else k=!0
if(k&&!B.b.J(l,"/"))l="/"+l
k=h.r
j=m<k?B.b.v(q,m+1,k):g
m=h.r
i=m<q.length?B.b.L(q,m+1):g
return A.lR(a,p,n,o,l,j,i)},
jC(a){return this.dc(A.aP(a))},
dc(a){if(a instanceof A.ci)return this.nr(this,a)
return this.ir().dc(a)},
nr(a,b){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c=b.b
if(c>0)return b
s=b.c
if(s>0){r=a.b
if(r<=0)return b
q=r===4
if(q&&B.b.J(a.a,"file"))p=b.e!==b.f
else if(q&&B.b.J(a.a,"http"))p=!b.hQ("80")
else p=!(r===5&&B.b.J(a.a,"https"))||!b.hQ("443")
if(p){o=r+1
return new A.ci(B.b.v(a.a,0,o)+B.b.L(b.a,c+1),r,s+o,b.d+o,b.e+o,b.f+o,b.r+o,a.w)}else return this.ir().dc(b)}n=b.e
c=b.f
if(n===c){s=b.r
if(c<s){r=a.f
o=r-c
return new A.ci(B.b.v(a.a,0,r)+B.b.L(b.a,c),a.b,a.c,a.d,a.e,c+o,s+o,a.w)}c=b.a
if(s<c.length){r=a.r
return new A.ci(B.b.v(a.a,0,r)+B.b.L(c,s),a.b,a.c,a.d,a.e,a.f,s+(r-s),a.w)}return a.pF()}s=b.a
if(B.b.aa(s,"/",n)){m=a.e
l=A.Ah(this)
k=l>0?l:m
o=k-n
return new A.ci(B.b.v(a.a,0,k)+B.b.L(s,n),a.b,a.c,a.d,m,c+o,b.r+o,a.w)}j=a.e
i=a.f
if(j===i&&a.c>0){while(B.b.aa(s,"../",n))n+=3
o=j-n+1
return new A.ci(B.b.v(a.a,0,j)+"/"+B.b.L(s,n),a.b,a.c,a.d,j,c+o,b.r+o,a.w)}h=a.a
l=A.Ah(this)
if(l>=0)g=l
else for(g=j;B.b.aa(h,"../",g);)g+=3
f=0
for(;;){e=n+3
if(!(e<=c&&B.b.aa(s,"../",n)))break;++f
n=e}for(r=h.length,d="";i>g;){--i
if(!(i>=0&&i<r))return A.a(h,i)
if(h.charCodeAt(i)===47){if(f===0){d="/"
break}--f
d="/"}}if(i===g&&a.b<=0&&!B.b.aa(h,"/",j)){n-=f*3
d=""}o=i-n+d.length
return new A.ci(B.b.v(h,0,i)+d+B.b.L(s,n),a.b,a.c,a.d,j,c+o,b.r+o,a.w)},
gO(a){var s=this.x
return s==null?this.x=B.b.gO(this.a):s},
H(a,b){if(b==null)return!1
if(this===b)return!0
return t.eP.b(b)&&this.a===b.p(0)},
ir(){var s=this,r=null,q=s.gcI(),p=s.gfJ(),o=s.c>0?s.ge6():r,n=s.gfm()?s.gd8():r,m=s.a,l=s.f,k=B.b.v(m,s.e,l),j=s.r
l=l<j?s.gd9():r
return A.lR(q,p,o,n,k,l,j<m.length?s.ge4():r)},
p(a){return this.a},
$idP:1}
A.ls.prototype={}
A.jF.prototype={
p(a){return"Expando:null"}}
A.oF.prototype={
p(a){return"Promise was rejected with a value of `"+(this.a?"undefined":"null")+"`."}}
A.wu.prototype={
$1(a){var s,r,q,p
if(A.AU(a))return a
s=this.a
if(s.S(a))return s.i(0,a)
if(t.G.b(a)){r={}
s.m(0,a,r)
for(s=a.gae(),s=s.gu(s);s.k();){q=s.gn()
r[q]=this.$1(a.i(0,q))}return r}else if(t.tY.b(a)){p=[]
s.m(0,a,p)
B.a.F(p,J.xf(a,this,t.z))
return p}else return a},
$S:207}
A.wQ.prototype={
$1(a){return this.a.cz(this.b.h("0/?").a(a))},
$S:27}
A.wR.prototype={
$1(a){if(a==null)return this.a.d_(new A.oF(a===undefined))
return this.a.d_(a)},
$S:27}
A.jD.prototype={}
A.jf.prototype={
j(a,b){var s,r=this.b,q=b.a,p=r.i(0,q)
if(p!=null){B.a.m(this.a,p,b)
return}s=this.a
B.a.j(s,b)
r.m(0,q,s.length-1)},
gl(a){return this.a.length},
gE(a){return B.a.gE(this.a)},
gD(a){return B.a.gD(this.a)},
gW(a){return this.a.length===0},
gad(a){return this.a.length!==0},
gu(a){var s=this.a
return new J.b0(s,s.length,A.J(s).h("b0<1>"))},
se_(a){A.b6(a)}}
A.aX.prototype={
jz(){var s,r
if(this.ay==null)this.fh()
s=this.ay
r=s==null?null:s.dq()
return r==null?null:r.X()},
fh(){var s,r
if(this.ay!=null)return
s=this.ax
if(s!=null){r=s.dq().X()
this.ay=new A.jG(r)}}}
A.cZ.prototype={
b4(){return"CompressionType."+this.b}}
A.mS.prototype={}
A.jq.prototype={
gl(a){return this.e},
bI(a,b,c){var s,r,q,p,o,n,m=this
if(c<=b)return
s=m.d
r=s.length
q=r+c-b
p=new Uint8Array(q)
B.d.a7(p,0,r,s)
B.d.N(p,r,q,a,b)
m.e=m.e+(c-b)
s=m.c
o=A.uo(p,s.a,s.c,s.b)
n=o.a
s.c=o.b
s.b=o.c
s.a+=n
m.b.bI(p,0,n)
m.d=new Uint8Array(A.ak(A.aj(p,n,null)))},
bp(a,b){t.L.a(a)
return this.bI(a,0,a.length)},
av(a){return this.bp(a,null)},
b3(a,b){return A.l(A.aF("filtered output cannot be read back"))},
bX(a){return this.b3(a,null)}}
A.n_.prototype={
eP(){var s=this.a,r=s.gan()
if(r){this.e=!0
return 0}return s.P()},
ab(a){var s,r,q,p,o=this
if(a===0)return 0
if(o.d===0){o.d=8
o.c=o.eP()}for(s=0;r=o.d,a>r;){q=B.c.al(s,r)
p=o.c
if(!(r>=0&&r<9))return A.a(B.W,r)
s=q+(p&B.W[r])
a-=r
o.d=8
o.c=o.eP()}if(a>0){if(r===0){o.d=8
o.c=o.eP()}r=B.c.al(s,a)
q=o.c
p=o.d-a
q=B.c.cT(q,p)
if(!(a<9))return A.a(B.W,a)
s=r+(q&B.W[a])
o.d=p}return s}}
A.mM.prototype={
ou(a,b,c){return A.mw(b,c,new A.mO(this,!1,!1,a))},
lC(a,b,c){for(;;){if(!this.lf(a,b,!1))return!1
if(a.gan())return!0
if(A.Dr(a.aM(4,a.gU()).X()))return!0}},
lf(a,b,c){var s,r,q,p,o=this,n=new A.n_(a)
o.cx=o.CW=o.ch=o.ay=0
if(n.ab(8)!==66||n.ab(8)!==90||n.ab(8)!==104)return!1
s=o.a=n.ab(8)-48
if(s<1||s>9)return!1
for(r=0;!a.gan();){q=o.n5(n)
if(q<0)return!1
if(q===0){n.ab(8)
n.ab(8)
n.ab(8)
n.ab(8)
p=o.n6(n,b)
if(p<0||n.e)return!1
r=(r<<1|r>>>31)^p^4294967295}else if(q===2){if(n.d+a.gl(a)*8<32)return!1
n.ab(8)
n.ab(8)
n.ab(8)
n.ab(8)
if(n.e)return!1
b.bC()
return!0}}return!1},
n5(a){var s,r,q,p
for(s=!0,r=!0,q=0;q<6;++q){p=a.ab(8)
if(p!==B.ek[q])r=!1
if(p!==B.dK[q])s=!1
if(!s&&!r)return-1}return r?0:2},
n6(d6,d7){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8,b9,c0,c1,c2,c3,c4,c5,c6,c7,c8,c9,d0,d1,d2=this,d3=4294967295,d4=d6.ab(1),d5=((d6.ab(8)<<8|d6.ab(8))<<8|d6.ab(8))>>>0
d2.c=new Uint8Array(16)
for(s=0;s<16;++s){r=d2.c
q=d6.ab(1)
r.$flags&2&&A.f(r)
r[s]=q}d2.d=new Uint8Array(256)
for(s=0,p=0;s<16;++s,p+=16)if(d2.c[s]!==0)for(o=0;o<16;++o){r=d2.d
q=p+o
n=d6.ab(1)
r.$flags&2&&A.f(r)
if(!(q<256))return A.a(r,q)
r[q]=n}d2.my()
r=d2.fx
if(r===0)return-1
m=r+2
l=d6.ab(3)
if(l<2||l>6)return-1
r=d6.ab(15)
d2.ax=r
if(r<1)return-1
d2.w=new Uint8Array(18002)
d2.x=new Uint8Array(18002)
for(s=0;r=d2.ax,s<r;++s){for(o=0;;){if(d6.ab(1)===0)break;++o
if(o>=l)return-1}if(s<18002){r=d2.w
r.$flags&2&&A.f(r)
r[s]=o}}if(r>18002)d2.ax=18002
k=new Uint8Array(6)
for(s=0;s<l;++s){if(!(s<6))return A.a(k,s)
k[s]=s}for(r=d2.ax,q=d2.x,n=d2.w,j=q.$flags|0,s=0;s<r;++s){if(!(s<18002))return A.a(n,s)
i=n[s]
if(!(i<6))return A.a(k,i)
h=k[i]
for(;i>0;i=g){g=i-1
k[i]=k[g]}k[0]=h
j&2&&A.f(q)
q[s]=h}d2.fr=t.d5.a(A.af(6,$.BZ(),!1,t.p))
for(f=0;f<l;++f){r=d2.fr
B.a.m(r,f,new Uint8Array(258))
e=d6.ab(5)
for(s=0;s<m;++s){for(;;){if(e<1||e>20)return-1
if(d6.ab(1)===0)break
e=d6.ab(1)===0?e+1:e-1}r=d2.fr
if(!(f<6))return A.a(r,f)
r=r[f]
r.$flags&2&&A.f(r)
if(!(s<r.length))return A.a(r,s)
r[s]=e}}r=$.BY()
q=t.fO
n=t.oT
d2.y=n.a(A.af(6,r,!1,q))
d2.z=n.a(A.af(6,r,!1,q))
d2.Q=n.a(A.af(6,r,!1,q))
d2.as=new Int32Array(6)
for(f=0;f<l;++f){r=d2.y
B.a.m(r,f,new Int32Array(258))
r=d2.z
B.a.m(r,f,new Int32Array(258))
r=d2.Q
B.a.m(r,f,new Int32Array(258))
for(r=d2.fr,d=32,c=0,s=0;s<m;++s){if(!(f<6))return A.a(r,f)
q=r[f]
if(!(s<q.length))return A.a(q,s)
b=q[s]
if(b>c)c=b
if(b<d)d=b}q=d2.y
if(!(f<6))return A.a(q,f)
d2.m6(q[f],d2.z[f],d2.Q[f],r[f],d,c,m)
r=d2.as
r.$flags&2&&A.f(r)
r[f]=d}a=d2.fx+1
r=d2.a
r===$&&A.k()
a0=1e5*r
d2.at=new Int32Array(256)
r=d2.f=new Uint8Array(4096)
q=new Int32Array(16)
d2.r=q
for(a1=4095,a2=15;a2>=0;--a2){for(n=a2*16,a3=15;a3>=0;--a3){if(!(a1>=0&&a1<4096))return A.a(r,a1)
r[a1]=n+a3;--a1}q[a2]=a1+1}d2.ay=0
d2.ch=-1
a4=d2.eH(d6)
if(a4<0)return-1
for(a5=0;;){if(a4===a)break
if(a4===0||a4===1){a6=-1
a7=1
do{if(a7>=2097152)return-1
if(a4===0)a6+=a7
else if(a4===1)a6+=2*a7
a7*=2
a4=d2.eH(d6)}while(a4===0||a4===1);++a6
r=d2.e
r===$&&A.k()
q=d2.f
n=d2.r[0]
if(!(n>=0&&n<4096))return A.a(q,n)
n=q[n]
if(!(n>=0&&n<256))return A.a(r,n)
a8=r[n]
n=d2.at
if(!(a8<256))return A.a(n,a8)
r=n[a8]
n.$flags&2&&A.f(n)
n[a8]=r+a6
r=a5+a6
a9=d2.b
if(a9===$)a9=d2.b=new Uint32Array(16384)
if(r>a9.length)d2.hI(r,a0)
while(a6>0){if(a5>=a0)return-1
a9=d2.b
if(a9===$)a9=d2.b=new Uint32Array(16384)
a9.$flags&2&&A.f(a9)
if(!(a5>=0&&a5<a9.length))return A.a(a9,a5)
a9[a5]=a8;++a5;--a6}continue}else{if(a5>=a0)return-1
b0=a4-1
r=d2.r
q=d2.f
if(b0<16){b1=r[0]
r=b1+b0
if(!(r>=0&&r<4096))return A.a(q,r)
a8=q[r]
for(r=q.$flags|0;b0>3;){b2=b1+b0
n=b2-1
if(!(n>=0&&n<4096))return A.a(q,n)
j=q[n]
r&2&&A.f(q)
if(!(b2>=0&&b2<4096))return A.a(q,b2)
q[b2]=j
j=b2-2
if(!(j>=0))return A.a(q,j)
q[n]=q[j]
n=b2-3
if(!(n>=0))return A.a(q,n)
q[j]=q[n]
j=b2-4
if(!(j>=0))return A.a(q,j)
q[n]=q[j]
b0-=4}while(b0>0){n=b1+b0
j=n-1
if(!(j>=0&&j<4096))return A.a(q,j)
j=q[j]
r&2&&A.f(q)
if(!(n>=0&&n<4096))return A.a(q,n)
q[n]=j;--b0}r&2&&A.f(q)
if(!(b1>=0&&b1<4096))return A.a(q,b1)
q[b1]=a8}else{b3=B.c.I(b0,16)
b4=B.c.B(b0,16)
if(!(b3>=0&&b3<16))return A.a(r,b3)
b1=r[b3]+b4
if(!(b1>=0&&b1<4096))return A.a(q,b1)
a8=q[b1]
for(n=q.$flags|0;j=r[b3],b1>j;b1=b5){b5=b1-1
if(!(b5>=0))return A.a(q,b5)
j=q[b5]
n&2&&A.f(q)
if(!(b1>=0))return A.a(q,b1)
q[b1]=j}r.$flags&2&&A.f(r)
r[b3]=j+1
while(b3>0){r[b3]=r[b3]-1
j=r[b3];--b3
b6=r[b3]+16-1
if(!(b6>=0&&b6<4096))return A.a(q,b6)
b6=q[b6]
n&2&&A.f(q)
if(!(j>=0&&j<4096))return A.a(q,j)
q[j]=b6}r[0]=r[0]-1
j=r[0]
n&2&&A.f(q)
if(!(j>=0&&j<4096))return A.a(q,j)
q[j]=a8
if(r[0]===0)for(a1=4095,a2=15;a2>=0;--a2){for(a3=15;a3>=0;--a3){n=r[a2]+a3
if(!(n>=0&&n<4096))return A.a(q,n)
n=q[n]
if(!(a1>=0&&a1<4096))return A.a(q,a1)
q[a1]=n;--a1}r[a2]=a1+1}}r=d2.at
q=d2.e
q===$&&A.k()
if(!(a8>=0&&a8<256))return A.a(q,a8)
q=q[a8]
if(!(q<256))return A.a(r,q)
n=r[q]
r.$flags&2&&A.f(r)
r[q]=n+1
a9=d2.b
if(a9===$)a9=d2.b=new Uint32Array(16384)
if(a5===a9.length)d2.hI(a5+1,a0)
a9=d2.b
if(a9===$)a9=d2.b=new Uint32Array(16384)
r=d2.e[a8]
a9.$flags&2&&A.f(a9)
if(!(a5>=0&&a5<a9.length))return A.a(a9,a5)
a9[a5]=r;++a5
a4=d2.eH(d6)
continue}}if(d5>=a5)return-1
for(r=d2.at,s=0;s<=255;++s){q=r[s]
if(q<0||q>a5)return-1}r=d2.dy=new Int32Array(257)
r[0]=0
for(q=d2.at,s=1;s<=256;++s)r[s]=q[s-1]
for(s=1;s<=256;++s)r[s]=r[s]+r[s-1]
for(s=0;s<=256;++s){q=r[s]
if(q<0||q>a5)return-1}for(s=1;s<=256;++s)if(r[s-1]>r[s])return-1
for(s=0;s<a5;++s){a9=d2.b
if(a9===$){a9=d2.b=new Uint32Array(16384)
b7=a9}else b7=a9
if(!(s<a9.length))return A.a(a9,s)
a8=a9[s]&255
r=d2.dy
q=r[a8]
if(!(q>=0&&q<b7.length))return A.a(b7,q)
n=b7[q]
b7.$flags&2&&A.f(b7)
b7[q]=(n|s<<8)>>>0
n=r[a8]
r.$flags&2&&A.f(r)
r[a8]=n+1}r=d2.gc4()
if(!(d5<r.length))return A.a(r,d5)
b8=r[d5]>>>8
r=d4!==0
if(r){if(b8>=1e5*d2.a)return-1
q=d2.gc4()
if(!(b8<q.length))return A.a(q,b8)
b8=q[b8]
b9=b8>>>8
c0=b8&255^0
b8=b9
c1=618
c2=1}else{if(b8>=1e5*d2.a)return d3
q=d2.gc4()
if(!(b8<q.length))return A.a(q,b8)
b8=q[b8]
c0=b8&255
b8=b8>>>8
c1=0
c2=0}c3=a5+1
c4=d3
if(r)for(c5=0,c6=0,c7=1;;c6=c0,c0=c9){for(r=c6&255;;){if(c5===0)break
d7.bH(c6)
q=c4>>>24&255^r
if(!(q<256))return A.a(B.z,q)
c4=(c4<<8^B.z[q])>>>0;--c5}if(c7===c3)return c4
if(c7>c3)return-1
a9=d2.b
if(a9===$){a9=d2.b=new Uint32Array(16384)
b7=a9}else b7=a9
if(!(b8>=0&&b8<a9.length))return A.a(a9,b8)
b8=a9[b8]
b9=b8>>>8
if(c1===0){if(!(c2<512))return A.a(B.A,c2)
c1=B.A[c2];++c2
if(c2===512)c2=0}--c1
r=c1===1?1:0
c8=b8&255^r;++c7
c5=1
if(c7===c3){c9=c0
b8=b9
continue}if(c8!==c0){c9=c8
b8=b9
continue}r=b7.length
if(!(b9<r))return A.a(b7,b9)
b8=b7[b9]
b9=b8>>>8
if(c1===0){if(!(c2<512))return A.a(B.A,c2)
c1=B.A[c2];++c2
if(c2===512)c2=0}--c1
q=c1===1?1:0
c8=b8&255^q;++c7
if(c7===c3){c9=c0
b8=b9
c5=2
continue}if(c8!==c0){c9=c8
b8=b9
c5=2
continue}if(!(b9<r))return A.a(b7,b9)
b8=b7[b9]
b9=b8>>>8
if(c1===0){if(!(c2<512))return A.a(B.A,c2)
c1=B.A[c2];++c2
if(c2===512)c2=0}--c1
q=c1===1?1:0
c8=b8&255^q;++c7
if(c7===c3){c9=c0
b8=b9
c5=3
continue}if(c8!==c0){c9=c8
b8=b9
c5=3
continue}if(!(b9<r))return A.a(b7,b9)
b8=b7[b9]
b9=b8>>>8
if(c1===0){if(!(c2<512))return A.a(B.A,c2)
c1=B.A[c2];++c2
if(c2===512)c2=0}--c1
q=c1===1?1:0
c5=(b8&255^q)+4
if(!(b9<r))return A.a(b7,b9)
b8=b7[b9]
b9=b8>>>8
if(c1===0){if(!(c2<512))return A.a(B.A,c2)
c1=B.A[c2];++c2
if(c2===512)c2=0}--c1
r=c1===1?1:0
c9=b8&255^r
c7=c7+1+1
b8=b9}else for(d0=c0,c5=0,c6=0,c7=1;;c6=d0,d0=d1){if(c5>0){for(r=c6&255;;){if(c5===1)break
d7.bH(c6)
q=c4>>>24&255^r
if(!(q<256))return A.a(B.z,q)
c4=c4<<8^B.z[q];--c5}d7.bH(c6)
r=c4>>>24&255^r
if(!(r<256))return A.a(B.z,r)
c4=(c4<<8^B.z[r])>>>0}if(c7>c3)return-1
if(c7===c3)return c4
r=1e5*d2.a
if(b8>=r)return-1
a9=d2.b
if(a9===$){a9=d2.b=new Uint32Array(16384)
b7=a9}else b7=a9
if(!(b8>=0&&b8<a9.length))return A.a(a9,b8)
b8=a9[b8]
c8=b8&255
b8=b8>>>8;++c7
c5=0
if(c8!==d0){d7.bH(d0)
r=c4>>>24&255^d0&255
if(!(r<256))return A.a(B.z,r)
c4=(c4<<8^B.z[r])>>>0
d1=c8
continue}if(c7===c3){d7.bH(d0)
r=c4>>>24&255^d0&255
if(!(r<256))return A.a(B.z,r)
c4=(c4<<8^B.z[r])>>>0
d1=d0
continue}if(b8>=r)return-1
q=b7.length
if(!(b8<q))return A.a(b7,b8)
b8=b7[b8]
c8=b8&255
b8=b8>>>8;++c7
if(c7===c3){d1=d0
c5=2
continue}if(c8!==d0){d1=c8
c5=2
continue}if(b8>=r)return-1
if(!(b8<q))return A.a(b7,b8)
b8=b7[b8]
c8=b8&255
b8=b8>>>8;++c7
if(c7===c3){d1=d0
c5=3
continue}if(c8!==d0){d1=c8
c5=3
continue}if(b8>=r)return-1
if(!(b8<q))return A.a(b7,b8)
b8=b7[b8]
b9=b8>>>8
c5=(b8&255)+4
if(b9>=r)return-1
if(!(b9<q))return A.a(b7,b9)
b8=b7[b9]
d1=b8&255
b8=b8>>>8
c7=c7+1+1}return c4},
eH(a){var s,r,q,p,o=this,n=o.ay
if(n===0){n=++o.ch
s=o.ax
s===$&&A.k()
if(n>=s)return-1
s=o.ay=50
r=o.x
r===$&&A.k()
if(!(n>=0&&n<18002))return A.a(r,n)
n=r[n]
o.CW=n
r=o.as
r===$&&A.k()
if(!(n<6))return A.a(r,n)
o.cx=r[n]
r=o.y
r===$&&A.k()
o.cy=r[n]
r=o.Q
r===$&&A.k()
o.db=r[n]
r=o.z
r===$&&A.k()
o.dx=r[n]
n=s}o.ay=n-1
q=o.cx
p=a.ab(q)
for(;;){if(q>20)return-1
n=o.cy
n===$&&A.k()
if(!(q>=0&&q<n.length))return A.a(n,q)
if(p<=n[q])break;++q
p=(p<<1|a.ab(1))>>>0}n=o.dx
n===$&&A.k()
if(!(q>=0&&q<n.length))return A.a(n,q)
n=p-n[q]
if(n<0||n>=258)return-1
s=o.db
s===$&&A.k()
if(!(n>=0&&n<s.length))return A.a(s,n)
return s[n]},
m6(a,b,c,d,e,f,g){var s,r,q,p,o,n,m,l,k,j
for(s=d.length,r=c.$flags|0,q=e,p=0;q<=f;++q)for(o=0;o<g;++o){if(!(o<s))return A.a(d,o)
if(d[o]===q){r&2&&A.f(c)
if(!(p>=0&&p<c.length))return A.a(c,p)
c[p]=o;++p}}for(r=b.$flags|0,q=0;q<23;++q){r&2&&A.f(b)
if(!(q<b.length))return A.a(b,q)
b[q]=0}for(n=b.length,q=0;q<g;++q){if(!(q<s))return A.a(d,q)
m=d[q]+1
if(!(m>=0&&m<n))return A.a(b,m)
l=b[m]
r&2&&A.f(b)
b[m]=l+1}for(q=1;q<23;++q){if(!(q<n))return A.a(b,q)
s=b[q]
m=q-1
if(!(m<n))return A.a(b,m)
m=b[m]
r&2&&A.f(b)
b[q]=s+m}for(s=a.$flags|0,q=0;q<23;++q){s&2&&A.f(a)
if(!(q<a.length))return A.a(a,q)
a[q]=0}for(q=e,k=0;q<=f;q=j){j=q+1
if(!(j>=0&&j<n))return A.a(b,j)
m=b[j]
if(!(q>=0&&q<n))return A.a(b,q)
k+=m-b[q]
s&2&&A.f(a)
if(!(q<a.length))return A.a(a,q)
a[q]=k-1
k=k<<1>>>0}for(q=e+1,s=a.length;q<=f;++q){m=q-1
if(!(m>=0&&m<s))return A.a(a,m)
m=a[m]
if(!(q>=0&&q<n))return A.a(b,q)
l=b[q]
r&2&&A.f(b)
b[q]=(m+1<<1>>>0)-l}},
my(){var s,r,q,p=this
p.fx=0
p.e=new Uint8Array(256)
for(s=0;s<256;++s){r=p.d
r===$&&A.k()
if(r[s]!==0){r=p.e
q=p.fx++
r.$flags&2&&A.f(r)
if(!(q<256))return A.a(r,q)
r[q]=s}}},
hI(a,b){var s,r=this,q=r.gc4().length*2
if(q<a)q=a
if(q>b)q=b
if(q>r.gc4().length){s=new Uint32Array(q)
B.n.a7(s,0,r.gc4().length,r.gc4())
r.b=s}},
gc4(){var s=this.b
if(s===$)s=this.b=new Uint32Array(16384)
return s}}
A.mO.prototype={
$1(a){var s=this,r=s.b
return A.fT("bzip2",r,s.c,new A.mN(s.a,s.d,a,r))},
$S:18}
A.mN.prototype={
$0(){var s=this
return s.a.lC(s.b,s.c,s.d)},
$S:12}
A.jI.prototype={
d0(a){var s,r
t.L.a(a)
s=A.eo(A.By(a.length))
B.c1.d1(A.bq(a,B.f,null,null),s,!1,null,!1)
r=s.b1()
return r}}
A.od.prototype={
kD(){var s,r,q,p=this
for(s=p.r,r=0;r<12;++r){q=new Uint16Array(16)
B.p.R(q,0,16,1024)
B.a.j(s,new A.fh(q))}s=A.dL(12)
p.w!==$&&A.G()
p.w=s
s=A.dL(12)
p.x!==$&&A.G()
p.x=s
for(s=p.y,r=0;r<12;++r){q=new Uint16Array(16)
B.p.R(q,0,16,1024)
B.a.j(s,new A.fh(q))}s=A.dL(12)
p.z!==$&&A.G()
p.z=s
s=A.dL(12)
p.Q!==$&&A.G()
p.Q=s
s=p.a
q=A.dL(514)
p.at!==$&&A.G()
p.at=new A.lz(s,q)
q=A.dL(514)
p.ax!==$&&A.G()
p.ax=new A.lz(s,q)
q=A.dL(396)
p.ay!==$&&A.G()
p.ay=new A.t4(s,q)
p.b_()},
fI(a){var s,r,q,p,o,n=this,m=n.dy
if(m<=a+(a>>>2))return
s=n.b
r=n.c
q=B.c.al(1,s>r?s:r)-1
p=((a+q&~q)>>>0)+((m&q)>>>0)
o=n.dx
B.d.N(o,0,p,o,m-p)
n.dy=p},
eb(a,b,c,d){var s,r,q,p,o,n=this,m=1024
n.b=c==null?n.b:c
s=b==null?n.c:b
n.c=s
r=a==null?n.d:a
n.d=r
n.e=8-r
n.f=B.c.al(1,s)-1
n.db=B.an
n.cy=n.cx=n.CW=n.ch=0
q=B.c.al(1,s+r)*768
if(n.as.a.length!==q)n.as=A.dL(q)
for(s=n.r,r=s.length,p=0;p<s.length;s.length===r||(0,A.o)(s),++p){o=s[p].a
B.p.R(o,0,o.length,m)}s=n.w
s===$&&A.k()
s=s.a
B.p.R(s,0,s.length,m)
s=n.x
s===$&&A.k()
s=s.a
B.p.R(s,0,s.length,m)
for(s=n.y,r=s.length,p=0;p<s.length;s.length===r||(0,A.o)(s),++p){o=s[p].a
B.p.R(o,0,o.length,m)}s=n.z
s===$&&A.k()
s=s.a
B.p.R(s,0,s.length,m)
s=n.Q
s===$&&A.k()
s=s.a
B.p.R(s,0,s.length,m)
s=n.as.a
B.p.R(s,0,s.length,m)
s=n.at
s===$&&A.k()
s=s.b.a
B.p.R(s,0,s.length,m)
s=n.ax
s===$&&A.k()
s=s.b.a
B.p.R(s,0,s.length,m)
s=n.ay
s===$&&A.k()
s=s.b.a
B.p.R(s,0,s.length,m)
if(d){n.dx=new Uint8Array(0)
n.dy=0}},
fB(a){return this.eb(null,null,null,a)},
b_(){return this.eb(null,null,null,!1)},
f2(a){var s,r,q=this,p=q.dy,o=p+a,n=q.dx,m=n.length
if(o>m){if(m===0)m=o
while(m<o)m*=2
s=q.fr
if(s>0&&m>s&&s>=o)m=s
r=new Uint8Array(m)
if(p>0)B.d.a7(r,0,p,n)
q.dx=r}return p},
hw(a){var s,r,q,p,o,n,m=this,l=B.c.ai(1,m.b)-1
m.go=a
s=m.a
r=m.r
for(;;){q=m.dy
if(!(q<a&&s.d<=s.e-48))break
p=(q&l)>>>0
o=m.db.a
if(!(o<r.length))return A.a(r,o)
if(s.bT(r[o].a,p)===0)m.ht()
else{o=m.w
o===$&&A.k()
if(s.bT(o.a,m.db.a)===0)m.hu(p)
else m.hx(p)}}for(;n=m.dy,n<a;q=n){if(s.d>s.e){m.dy=q
return}p=(n&l)>>>0
o=m.db.a
if(!(o<r.length))return A.a(r,o)
if(s.bT(r[o].a,p)===0)m.ht()
else{o=m.w
o===$&&A.k()
if(s.bT(o.a,m.db.a)===0)m.hu(p)
else m.hx(p)}}if(s.d>s.e)m.dy=q
if(m.fy)m.dy=m.id},
iW(a,b,c){var s,r,q,p=this
if(b>2097152){p.lx(a,b,c)
return}s=p.a
s.fX(a.X())
s.j9()
r=p.fy=!1
q=p.dy
p.f2(b)
p.hw(q+b)
c.bI(p.dx,q,p.dy)
if(s.d>s.e?!p.fy:r)throw A.e(A.aB("LZMA data is truncated or corrupt"))},
lx(a,b,c){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e=this,d=e.a
d.fX(A.zt(a,65536))
d.j9()
e.fy=!1
s=e.dy
r=s+b
q=s
for(;;){if(!(q<r&&!e.fy))break
if(d.e-d.d<65536&&!a.gan()){q=A.zt(a,65536)
p=d.e
o=d.d
n=p-o
p=n+q.length
m=p+64
l=d.c
if(l.length<m)k=new Uint8Array(m)
else k=l
B.d.N(k,0,n,l,o)
B.d.a7(k,n,p,q)
B.d.R(k,p,m,0)
d.c=k
d.d=0
d.e=p}q=e.dy
j=r-q
i=j<2048?j:2048
h=q+i
g=r-h
e.f2(i+(g<272?g:272))
e.hw(h)
if(d.d>d.e||e.dy>r)break
q=e.dy
if(q-s>=65536){c.bI(e.dx,s,q)
f=e.dy
q=e.fx
if(q>0)e.fI(q)
s=e.dy
r-=f-s
q=s}}if(d.d<=d.e&&!e.fy&&e.dy!==r)throw A.e(A.aB("LZMA output exceeds the declared size"))
c.bI(e.dx,s,e.dy)
if(d.d>d.e&&!e.fy)throw A.e(A.aB("LZMA data is truncated or corrupt"))},
ht(){var s,r,q,p,o,n,m,l=this,k=l.dy
if(k>0){s=l.dx
r=k-1
if(!(r<s.length))return A.a(s,r)
q=s[r]}else q=0
p=(B.c.cT(q,l.e)+B.c.al((k&l.f)>>>0,l.d))*768
o=l.as.a
if(l.db.a<7)n=l.a.oo(o,p)
else{m=k-l.ch-1
if(m<0)throw A.e(A.aB("LZMA match byte refers outside the dictionary"))
k=l.dx
if(!(m<k.length))return A.a(k,m)
n=l.a.ot(o,p,k[m])}k=l.dx
s=l.dy
k.$flags&2&&A.f(k)
if(!(s>=0&&s<k.length))return A.a(k,s)
k[s]=n
l.dy=s+1
s=l.db.a
if(!(s<12))return A.a(B.aU,s)
s=B.aU[s]
if(!(s<12))return A.a(B.aV,s)
l.db=B.aV[s]},
hu(a){var s,r,q,p=this,o=p.at
o===$&&A.k()
s=o.a.iU(o.b.a,a)
o=p.ay
o===$&&A.k()
r=s-2
if(r>3)r=3
q=o.a.oq(o.b.a,r)
if(q===4294967295){p.fy=!0
p.id=p.dy
p.dy=p.go
return}p.f1(q,s)
p.cy=p.cx
p.cx=p.CW
p.CW=p.ch
p.ch=q
p.db=p.db.a<7?B.bv:B.bu},
hx(a){var s,r,q,p=this,o=p.a,n=p.x
n===$&&A.k()
if(o.bT(n.a,p.db.a)===0){n=p.y
s=p.db.a
if(!(s<n.length))return A.a(n,s)
s=o.bT(n[s].a,a)
r=p.ch
if(s===0){p.f1(r,1)
p.db=p.db.a<7?B.bx:B.ao
return}}else{n=p.z
n===$&&A.k()
if(o.bT(n.a,p.db.a)===0){r=p.CW
p.CW=p.ch
p.ch=r}else{n=p.Q
n===$&&A.k()
n=o.bT(n.a,p.db.a)
r=p.cx
if(n===0){p.cx=p.CW
p.CW=p.ch
p.ch=r}else{q=p.cy
p.cy=r
p.cx=p.CW
p.CW=p.ch
p.ch=q
r=q}}}o=p.ax
o===$&&A.k()
p.f1(r,o.a.iU(o.b.a,a))
p.db=p.db.a<7?B.bw:B.ao},
f1(a,b){var s,r,q,p,o,n,m,l=this,k=l.dy,j=k-a-1,i=!0
if(j>=0)if(k+b<=l.dx.length){i=l.fx
i=i>0&&a>=i}if(i)throw A.e(A.aB("LZMA match refers outside the dictionary"))
if(a===0){i=l.dx
if(!(j>=0&&j<i.length))return A.a(i,j)
B.d.R(i,k,k+b,i[j])
l.dy+=b}else if(a>=b){s=k+b
if(b<=16){for(i=l.dx,r=i.length,q=i.$flags|0,p=j;k<s;k=o,p=n){o=k+1
n=p+1
if(!(p>=0&&p<r))return A.a(i,p)
m=i[p]
q&2&&A.f(i)
if(!(k>=0&&k<r))return A.a(i,k)
i[k]=m}l.dy=s}else{i=l.dx
B.d.N(i,k,s,i,j)
l.dy+=b}}else{s=k+b
for(i=l.dx,r=i.length,q=i.$flags|0,p=j;k<s;k=o,p=n){o=k+1
n=p+1
if(!(p>=0&&p<r))return A.a(i,p)
m=i[p]
q&2&&A.f(i)
if(!(k>=0&&k<r))return A.a(i,k)
i[k]=m}l.dy=s}},
soz(a){this.fx=A.q(a)}}
A.bI.prototype={
b4(){return"_LzmaState."+this.b}}
A.lz.prototype={}
A.t4.prototype={}
A.fh.prototype={}
A.p_.prototype={
fX(a){var s=this,r=a.length,q=r+64,p=s.c
if(p.length<q)p=s.c=new Uint8Array(q)
B.d.a7(p,0,r,a)
B.d.R(p,r,q,0)
s.d=0
s.e=r},
j9(){var s,r,q,p,o,n=this
n.b=0
n.a=4294967295
s=++n.d
for(r=s,q=0,s=0;q<4;++q,s=r,r=o){p=n.c
o=r+1
n.d=o
if(!(r<p.length))return A.a(p,r)
r=(s<<8|p[r])>>>0
n.b=r}},
bT(a,b){var s,r,q,p,o,n=this,m=n.a
if(m<16777216){m=n.a=m<<8>>>0
s=n.b
r=n.c
q=n.d++
if(!(q<r.length))return A.a(r,q)
n.b=(s<<8|r[q])>>>0}if(!(b<a.length))return A.a(a,b)
p=a[b]
o=B.c.K(m,11)*p
s=n.b
if(s<o){n.a=o
m=B.c.K(2048-p,5)
a.$flags&2&&A.f(a)
a[b]=p+m
return 0}n.a=m-o
n.b=s-o
a.$flags&2&&A.f(a)
a[b]=p-(p>>>5)
return 1},
oo(a,b){var s,r,q,p,o,n,m,l,k,j,i=this,h=i.c,g=i.d,f=i.a,e=i.b
for(s=a.$flags|0,r=a.length,q=h.length,p=1,o=0;o<8;++o){if(f<16777216){f=f<<8>>>0
n=g+1
if(!(g<q))return A.a(h,g)
e=(e<<8|h[g])>>>0
g=n}m=b+p
if(!(m>=0&&m<r))return A.a(a,m)
l=a[m]
k=B.c.K(f,11)*l
p=p<<1>>>0
if(e<k){j=B.c.K(2048-l,5)
s&2&&A.f(a)
a[m]=l+j
f=k}else{f-=k
e-=k
s&2&&A.f(a)
a[m]=l-(l>>>5)
p=(p|1)>>>0}}i.a=f
i.b=e
i.d=g
return p&255},
ot(a,a0,a1){var s,r,q,p,o,n,m,l,k,j,i,h,g,f=this,e=f.c,d=f.d,c=f.a,b=f.b
for(s=a.$flags|0,r=a0+256,q=a.length,p=e.length,o=1,n=7;n>=0;){if(c<16777216){c=c<<8>>>0
m=d+1
if(!(d<p))return A.a(e,d)
b=(b<<8|e[d])>>>0
d=m}l=B.c.cT(a1,n)&1
k=r+(l<<8)+o
if(!(k>=0&&k<q))return A.a(a,k)
j=a[k]
i=B.c.K(c,11)*j
if(b<i){h=B.c.K(2048-j,5)
s&2&&A.f(a)
a[k]=j+h
c=i
g=0}else{c-=i
b-=i
s&2&&A.f(a)
a[k]=j-(j>>>5)
g=1}o=(o<<1|g)>>>0;--n
if(g!==l)break}while(n>=0){if(c<16777216){c=c<<8>>>0
m=d+1
if(!(d<p))return A.a(e,d)
b=(b<<8|e[d])>>>0
d=m}k=a0+o
if(!(k>=0&&k<q))return A.a(a,k)
j=a[k]
i=B.c.K(c,11)*j
o=o<<1>>>0
if(b<i){r=B.c.K(2048-j,5)
s&2&&A.f(a)
a[k]=j+r
c=i}else{c-=i
b-=i
s&2&&A.f(a)
a[k]=j-(j>>>5)
o=(o|1)>>>0}--n}f.a=c
f.b=b
f.d=d
return o&255},
iU(a0,a1){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e=this,d=e.c,c=e.d,b=e.a,a=e.b
if(b<16777216){b=b<<8>>>0
s=c+1
if(!(c<d.length))return A.a(d,c)
a=(a<<8|d[c])>>>0
c=s}r=a0.length
if(0>=r)return A.a(a0,0)
q=a0[0]
p=B.c.K(b,11)*q
o=a0.$flags|0
if(a<p){n=B.c.K(2048-q,5)
o&2&&A.f(a0)
a0[0]=q+n
b=p
m=0}else{b-=p
a-=p
o&2&&A.f(a0)
a0[0]=q-(q>>>5)
m=1}l=3
if(m===0){k=2+(a1<<3>>>0)
j=2}else{if(b<16777216){b=b<<8>>>0
s=c+1
if(!(c<d.length))return A.a(d,c)
a=(a<<8|d[c])>>>0
c=s}if(1>=r)return A.a(a0,1)
q=a0[1]
p=B.c.K(b,11)*q
if(a<p){n=B.c.K(2048-q,5)
o&2&&A.f(a0)
a0[1]=q+n
b=p
m=0}else{b-=p
a-=p
o&2&&A.f(a0)
a0[1]=q-(q>>>5)
m=1}if(m===0){k=130+(a1<<3>>>0)
j=10}else{k=258
l=8
j=18}}for(n=d.length,i=1,h=0;h<l;++h){if(b<16777216){b=b<<8>>>0
s=c+1
if(!(c<n))return A.a(d,c)
a=(a<<8|d[c])>>>0
c=s}g=k+i
if(!(g>=0&&g<r))return A.a(a0,g)
q=a0[g]
p=B.c.K(b,11)*q
i=i<<1>>>0
if(a<p){f=B.c.K(2048-q,5)
o&2&&A.f(a0)
a0[g]=q+f
b=p}else{b-=p
a-=p
o&2&&A.f(a0)
a0[g]=q-(q>>>5)
i=(i|1)>>>0}}e.a=b
e.b=a
e.d=c
return j+i-B.c.ai(1,l)},
oq(a3,a4){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c=this,b=c.c,a=c.d,a0=c.a,a1=c.b,a2=a4<<6>>>0
for(s=a3.$flags|0,r=a3.length,q=b.length,p=1,o=0;o<6;++o){if(a0<16777216){a0=a0<<8>>>0
n=a+1
if(!(a<q))return A.a(b,a)
a1=(a1<<8|b[a])>>>0
a=n}m=a2+p
if(!(m>=0&&m<r))return A.a(a3,m)
l=a3[m]
k=B.c.K(a0,11)*l
p=p<<1>>>0
if(a1<k){j=B.c.K(2048-l,5)
s&2&&A.f(a3)
a3[m]=l+j
a0=k}else{a0-=k
a1-=k
s&2&&A.f(a3)
a3[m]=l-(l>>>5)
p=(p|1)>>>0}}i=p-64
if(i<4){c.a=a0
c.b=a1
c.d=a
return i}h=B.c.K(i,1)-1
if(i<14){g=256+B.eh[i-4]
f=h
e=0}else{for(o=h-4,e=0;o>0;--o){if(a0<16777216){a0=a0<<8>>>0
n=a+1
if(!(a<q))return A.a(b,a)
a1=(a1<<8|b[a])>>>0
a=n}a0=B.c.K(a0,1)
e=e<<1>>>0
if(!(a1<a0)){a1-=a0;++e}}e=e<<4
g=380
f=4}for(p=1,o=0;o<f;++o){if(a0<16777216){a0=a0<<8>>>0
n=a+1
if(!(a<q))return A.a(b,a)
a1=(a1<<8|b[a])>>>0
a=n}m=g+p
if(!(m>=0&&m<r))return A.a(a3,m)
l=a3[m]
k=B.c.K(a0,11)*l
if(a1<k){j=B.c.K(2048-l,5)
s&2&&A.f(a3)
a3[m]=l+j
a0=k
d=0}else{a0-=k
a1-=k
s&2&&A.f(a3)
a3[m]=l-(l>>>5)
d=1}p=(p<<1|d)>>>0
e|=B.c.ai(d,o)}c.a=a0
c.b=a1
c.d=a
return(B.c.al(i&1|2,h)|e)>>>0}}
A.qG.prototype={
og(a,b){var s
this.r=null
s=a.a
a.a=B.f
try{for(;;){if(!this.nE(a,b))return!1
if(!this.ns(a))return!1
if(a.gan())return!0}}finally{a.sdY(s)}},
nE(a,b){var s,r,q,p=this
p.f=a.gU()
p.c=0
B.a.bi(p.e)
s=p.b
s.fx=s.fr=0
s.fB(!0)
if(!p.na(a,b))return!1
while(!a.gan()){r=a.aM(1,a.gU()).P()
if(r===0){q=p.nb(a)
if(q<0)return!1
return p.n9(a,q)}if(!p.pC(a,b,(r+1)*4))return!1}if(p.r==null)p.r="Stream ended without a footer"
return!1},
ns(a){var s,r
for(s=0;!a.gan();){if(a.aM(1,a.gU()).P()!==0)break
a.a9(0,1);++s}r=B.c.B(s,4)===0
if(!r)if(this.r==null)this.r="Stream padding is not a multiple of four bytes"
return r},
na(a,b){var s,r,q,p,o,n=this,m="Invalid stream flags"
if(a.gl(a)<12){if(n.r==null)n.r="Truncated stream header"
return!1}s=a.ac(6).X()
r=s.length
if(0>=r)return A.a(s,0)
q=!1
if(s[0]===253){if(1>=r)return A.a(s,1)
if(s[1]===55){if(2>=r)return A.a(s,2)
if(s[2]===122){if(3>=r)return A.a(s,3)
if(s[3]===88){if(4>=r)return A.a(s,4)
if(s[4]===90){if(5>=r)return A.a(s,5)
r=s[5]===0}else r=q}else r=q}else r=q
q=r}}if(!q){if(n.r==null)n.r="Invalid XZ stream header signature"
return!1}p=a.ac(2)
if(p.P()!==0){if(n.r==null)n.r=m
return!1}r=p.P()
n.c=r
if((r&240)!==0){if(n.r==null)n.r=m
return!1}p.b_()
o=a.V()
if(A.eN(p.X(),0)!==o){if(n.r==null)n.r="Invalid stream header CRC checksum"
return!1}return!0},
pC(b0,b1,b2){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8=this,a9=b0.gU()
if(!a8.pD(b0,b2))return!1
f=a8.z
e=a8.Q
s=a8.as
r=a8.at
q=a8.ax
d=b0.gU()
p=b1.gl(b1)
c=a8.c&15
o=null
b=b1 instanceof A.db
a=!b
if(a)if(o==null)a0=r&&!0
else a0=!0
else a0=!1
if(a0){a1=o
n=a1==null?b1:a1
if(r){b=n
a=q
a2=new A.jq(b,new A.mS(a,a-5),new Uint8Array(0),b.a)}else a2=null
m=a2
try{b=m
if(b==null)b=n
if(!a8.eX(b0,b,s))return!1
b=m
if(b!=null){a=b.b
a0=b.d
a.bI(a0,0,a0.length)
b.d=new Uint8Array(0)}}finally{b=o
if(b!=null)b.bC()}}else if(r&&a){l=A.eo(e!=null&&e<=a8.w?e:null)
k=null
try{k=a8.eX(b0,l,s)}catch(a3){j=l.b1()
if(r){b=q
g=A.uo(j,b,0,b-5).a}else g=J.L(j)
i=g
b1.av(A.aj(j,0,i))
throw a3}a4=l.b1()
i=a4.length
if(r){b=q
i=A.uo(a4,b,0,b-5).a}if(!k){b1.av(A.aj(a4,0,i))
return!1}b1.av(a4)}else{h=!1
try{h=a8.eX(b0,b1,s)
if(!h)return!1}finally{if(r){a=q
g=A.uo(b1.bX(p),a,0,a-5).a
if(!h&&b){b=p
a=g
if(typeof b!=="number")return b.a5()
if(typeof a!=="number")return A.ab(a)
b1.b=b+a}}}}b=b0.gU()
a=b1.gl(b1)
a0=p
if(typeof a0!=="number")return A.ab(a0)
a5=a-a0
if(f!=null&&f!==b-d){if(a8.r==null)a8.r="Compressed data doesn't match the length in the block header"
return!1}if(e==null)e=a5
if(e!==a5){if(a8.r==null)a8.r="Uncompressed data doesn't match the length in the block header"
return!1}a6=a8.eY(b0,a8.f)
if(a6<0){if(a8.r==null)a8.r="Invalid block padding"
return!1}if(b0.gl(b0)<A.JK(c)){if(a8.r==null)a8.r="Block check is truncated"
return!1}switch(c){case 0:break
case 1:if(o!=null)b0.ft(4).X()
b0.V()
break
case 2:case 3:b0.a9(0,4)
break
case 4:a7=b0.ac(8).X()
if(o!=null)if(!o.iM(a7)){if(a8.r==null)a8.r="CRC64 check failed"
return!1}break
case 5:case 6:b0.a9(0,8)
break
case 7:case 8:case 9:b0.a9(0,16)
break
case 10:a7=b0.ac(32).X()
if(o!=null)if(!o.iM(a7)){if(a8.r==null)a8.r="SHA-256 check failed"
return!1}break
case 11:case 12:b0.a9(0,32)
break
case 13:case 14:case 15:b0.a9(0,64)
break}B.a.j(a8.e,new A.lT(b0.gU()-a9-a6,e))
return!0},
pD(a6,a7){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3=this,a4="Invalid filter in block header",a5="Invalid LZMA dictionary size"
if(a6.gl(a6)<a7){if(a3.r==null)a3.r="Truncated block header"
return!1}s=a6.ac(a7-4)
s.a9(0,1)
r=s.P()
if((r&60)!==0){if(a3.r==null)a3.r="Reserved bit is set in the block flags"
return!1}q=(r&3)+1
if((r&64)!==0){p=a3.c1(s)
if(p<0){if(a3.r==null)a3.r="Invalid compressed length in block header"
return!1}}else p=null
if((r&128)!==0){o=a3.c1(s)
if(o<0){if(a3.r==null)a3.r="Invalid uncompressed length in block header"
return!1}}else o=null
n=A.d([],t.t)
for(m=a3.ay,l=0,k=0;k<q;++k){j=a3.c1(s)
i=a3.c1(s)
if(j<0||i<0){if(a3.r==null)a3.r=a4
return!1}h=s.ac(i).X()
g=h.length
if(g!==i){if(a3.r==null)a3.r=a4
return!1}if(j===3){if(i!==1){if(a3.r==null)a3.r="Invalid delta filter distance"
return!1}if(0>=g)return A.a(h,0)
f=h[0]
B.a.j(n,j)
B.a.j(n,f)}else if(j===4){if(i!==0&&i!==4){if(a3.r==null)a3.r="Invalid x86 filter start offset"
return!1}if(i===4){if(0>=g)return A.a(h,0)
e=h[0]
if(1>=g)return A.a(h,1)
d=h[1]
if(2>=g)return A.a(h,2)
c=h[2]
if(3>=g)return A.a(h,3)
b=(e|d<<8|c<<16|h[3]<<24)>>>0}else b=0
B.a.j(n,j)
B.a.j(n,b)}else if(j===33){if(i!==1){if(a3.r==null)a3.r=a5
return!1}if(0>=g)return A.a(h,0)
a=h[0]
if(a>40){if(a3.r==null)a3.r=a5
return!1}else l=a===40?4294967295:B.c.ai(a&1|2,(a>>>1)+11)
if(l>m){if(a3.r==null)a3.r="LZMA dictionary size "+l+" exceeds maxDictionarySize "+m
return!1}B.a.j(n,j)
B.a.j(n,l)}else{B.a.j(n,j)
B.a.j(n,0)}}m=a3.b
m.fx=l
if(l>0&&l<1073741824)m.fr=l+(l>>>2)+2097152+16
if(a3.n8(s)<0){if(a3.r==null)a3.r="Invalid block header padding"
return!1}s.b_()
a0=a6.V()
if(A.eN(s.X(),0)!==a0){if(a3.r==null)a3.r="Invalid block header CRC checksum"
return!1}m=n.length
a1=!1
if(m===4){if(0>=m)return A.a(n,0)
if(n[0]===4){if(2>=m)return A.a(n,2)
g=n[2]===33
a1=g}}if(!a1)m=m!==2||B.a.gE(n)!==33
else m=!1
if(m){if(a3.r==null)a3.r="Unsupported filter chain; only LZMA2, optionally behind the x86 BCJ filter, is supported"
return!1}if(a1){if(1>=n.length)return A.a(n,1)
a2=n[1]}else a2=0
a3.z=p
a3.Q=o
a3.as=l
a3.at=a1
a3.ax=a2
return!0},
eX(a,b,c){var s,r=this
r.y=r.x=!0
while(!a.gan()){s=r.pE(a,b,c)
if(s!=null)return s}if(r.r==null)r.r="LZMA2 data ended without an end marker"
return!1},
pE(a1,a2,a3){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b=this,a="Truncated LZMA2 chunk",a0=null
if(a1.gan()){if(b.r==null)b.r=a
return!1}s=a1.P()
r=s===0
if(!r){q=s<128?s===1:(s>>>5&3)===3
if(b.x&&!q){if(b.r==null)b.r="The first LZMA2 chunk does not reset the dictionary"
return!1}b.x=!1
if(q)b.y=!0}if(s>=192)p=6
else if(s>=128)p=5
else{o=s>0?2:0
p=o}if(a1.gl(a1)<p){if(b.r==null)b.r=a
return!1}if((s&128)===0)if(r){b.b.fB(!0)
return!0}else{r=s===1
if(r||s===2){if(r)b.b.fB(!0)
n=((a1.P()<<8|a1.P())>>>0)+1
m=a1.gl(a1)<n?a1.gl(a1):n
r=b.b
o=a1.ac(m)
if(m<0)A.l(A.aB("Invalid LZMA2 uncompressed chunk size"))
l=o.ac(m).X()
o=l.length
if(o!==m)A.l(A.aB("Truncated LZMA2 uncompressed chunk"))
k=r.f2(m)
B.d.a6(r.dx,k,l)
r.dy+=o
a2.av(l)
r.fI(a3)
if(m<n){if(b.r==null)b.r=a
return!1}}else{if(b.r==null)b.r="Unknown LZMA2 control code "+s
return!1}}else{j=s>>>5&3
if(j<2&&b.y){if(b.r==null)b.r="LZMA2 chunk does not set new properties after a dictionary reset"
return!1}r=a1.P()
o=a1.P()
i=a1.P()
h=a1.P()
if(j>=2){g=a1.P()
if(g>224){if(b.r==null)b.r="Invalid LZMA properties byte"
return!1}f=g/45|0
g-=f*45
e=B.c.I(g,9)
d=g-e*9
if(d+e>4){if(b.r==null)b.r="Invalid LZMA literal context and position bits"
return!1}b.y=!1}else{f=a0
e=f
d=e}if(j>0)b.b.eb(d,e,f,j===3)
if(a1.ft(1).P()!==0){if(b.r==null)b.r="LZMA2 range coder does not start with 0"
return!1}c=b.b
c.iW(a1.ac(((i<<8|h)>>>0)+1),(((s&31)<<16|r<<8|o)>>>0)+1,a2)
if(c.fy||c.a.b!==0){if(b.r==null)b.r="LZMA data is corrupt"
return!1}c.fI(a3)}return a0},
nb(a){var s,r,q,p,o,n,m,l,k,j=this,i=a.gU()
a.a9(0,1)
s=j.c1(a)
r=j.e
if(s!==r.length){if(j.r==null)j.r="Stream index block count mismatch"
return-1}for(q=0;q<s;++q){p=j.c1(a)
o=j.c1(a)
if(!(q<r.length))return A.a(r,q)
n=r[q]
if(n.a!==p){if(j.r==null)j.r="Stream index compressed length mismatch"
return-1}if(n.b!==o){if(j.r==null)j.r="Stream index uncompressed length mismatch"
return-1}}if(j.eY(a,j.f)<0){if(j.r==null)j.r="Invalid stream index padding"
return-1}m=a.gU()-i
a.jD(m)
l=a.ac(m)
if(a.gl(a)<4){if(j.r==null)j.r="Truncated stream index"
return-1}k=a.V()
if(A.eN(l.X(),0)!==k){if(j.r==null)j.r="Invalid stream index CRC checksum"
return-1}return m+4},
n9(a,b){var s,r,q,p,o=this
if(a.gl(a)<12){if(o.r==null)o.r="Truncated stream footer"
return!1}s=a.V()
r=a.ac(6)
if((r.V()+1)*4!==b){if(o.r==null)o.r="Stream footer has invalid index size"
return!1}if(r.P()!==0){if(o.r==null)o.r="Invalid stream footer flags"
return!1}if(r.P()!==o.c){if(o.r==null)o.r="Stream footer flags don't match the header flags"
return!1}r.b_()
if(A.eN(r.X(),0)!==s){if(o.r==null)o.r="Invalid stream footer CRC checksum"
return!1}q=a.ac(2).X()
p=q.length
if(0>=p)return A.a(q,0)
if(q[0]===89){if(1>=p)return A.a(q,1)
p=q[1]!==90}else p=!0
if(p){if(o.r==null)o.r="Invalid XZ stream footer signature"
return!1}return!0},
c1(a){var s,r,q,p
for(s=0,r=1,q=0;q<9;++q){if(a.gan())return-1
p=a.P()
s+=(p&127)*r
if((p&128)===0){if(p===0&&q>0)return-1
return s}r*=128}return-1},
eY(a,b){var s
for(s=0;B.c.B(a.gU()-b,4)!==0;){if(a.gan()||a.P()!==0)return-1;++s}return s},
n8(a){return this.eY(a,0)}}
A.lT.prototype={}
A.rf.prototype={
gl(a){return this.r+this.f},
bp(a,b){var s,r,q=this
t.L.a(a)
b=a.length
if(b<=0)return
s=q.e
r=s.length
if(b>=r){q.bC()
s=A.aj(a,0,b)
q.hC(s)
return}if(q.f+b>r)q.bC()
r=q.f
B.d.a7(s,r,r+b,a)
q.f+=b},
av(a){return this.bp(a,null)},
bC(){var s=this,r=s.f
if(r===0)return
s.hC(A.aj(s.e,0,r))
s.f=0},
hC(a){var s,r=this,q=a.length
if(q===0)return
s=r.d
if(s===1)r.w=A.eN(a,r.w)
else if(s===4)r.y.a.qs(t.L.a(a))
else if(s===10)r.x.bV(a,0,q)
r.b.$2(r.c+r.r,a)
r.r+=q},
iM(a){var s,r,q,p,o=this,n=o.d
if(n===10){n=a.length
if(n!==32)return!1
s=o.x.ql()
for(r=0;r<32;++r){q=s[r]
if(!(r<n))return A.a(a,r)
if(q!==a[r])return!1}return!0}if(n!==1&&n!==4)return!0
if(n===4)return a.length===8&&o.y.qr(a,0)
n=a.length
if(n===0)return!1
for(r=n-1,p=0;r>=0;--r)p=(p<<8|a[r])>>>0
return p===o.w},
b3(a,b){return A.l(A.aF("An xz worker sink cannot be read back"))},
bX(a){return this.b3(a,null)}}
A.qD.prototype={
fg(a,b,c){var s=this.lA(a,b,!1,!0,null)
return s},
lA(a,b,c,d,e){return A.mw(b,e,new A.qF(this,a,!1,d))},
lB(a,b,c,d){return A.fT("XZ",!1,d,new A.qE(new A.qG(!1,A.zs(),A.d([],t.vs),this.a,this.b),a,b,!1))}}
A.qF.prototype={
$1(a){var s=this
return s.a.lB(s.b,a,s.c,s.d)},
$S:18}
A.qE.prototype={
$0(){var s,r,q=this
try{if(q.a.og(q.b,q.c))return!0}catch(r){s=A.au(r)
A.Bz(s)
if(!A.ys(s))throw r
throw A.e(A.aB("Invalid XZ archive: "+A.B(s)))}throw A.e(A.EP(q.a.r,q.d))},
$S:12}
A.rk.prototype={
j7(a,b,c,d){var s=!0
return new A.M(this.pi(a,b,c,d),t.C4)},
pi(a,b,c,d){var s=this
return function(){var r=a,q=b,p=c,o=d
var n=0,m=1,l=[],k=[],j,i,h,g,f,e
return function $async$j7(a0,a1,a2){if(a1===1){l.push(a2)
n=m}for(;;)switch(n){case 0:f=!0
e=r.c
m=2
i=s.hJ(r,p,o,f,q),h=i.$ti,i=new A.W(i.a(),h.h("W<1>")),h=h.c
case 5:if(!i.k()){n=6
break}g=i.b
j=g==null?h.a(g):g
r.c=A.q(e)
n=7
return a0.b=j,1
case 7:n=5
break
case 6:k.push(4)
n=3
break
case 2:k=[1]
case 3:m=1
r.c=A.q(e)
n=k.pop()
break
case 4:return 0
case 1:return a0.c=l.at(-1),3}}}},
hJ(a,b,c,d,e){return new A.M(this.m8(a,b,c,!0,e),t.C4)},
m8(a,b,c,d,e){var s=this
return function(){var r=a,q=b,p=c,o=d,n=e
var m=0,l=2,k=[],j,i,h,g,f,a0,a1,a2,a3,a4,a5
return function $async$hJ(a6,a7,a8){if(a7===1){k.push(a8)
m=l}for(;;)switch(m){case 0:a5=s.a=s.lQ(r)
if(a5<0){m=1
break}r.c=a5
if(r.V()!==101010256){m=1
break}r.a0()
s.c=r.a0()
r.a0()
s.e=r.a0()
s.f=r.V()
s.r=r.V()
j=r.a0()
if(p&&j>r.gl(0))throw A.e(A.aB("zip: archive comment is truncated"))
if(j>0)s.w=r.jA(j,!1)
s.nc(r)
s.r=s.r+A.xP(r,s.c)
i=s.i8(r)
a5=s.r
if(i>a5&&!s.cU(r,a5,33639248)){h=i-s.r
s.r=i}else h=0
a5=s.r
g=!0
if(a5>=0){f=s.f
a0=s.a
if(a5<=a0)g=p&&f>a0-a5}if(g){if(p)throw A.e(A.aB("zip: central directory is damaged"))
m=1
break}g=s.f
a1=r.en(Math.min(g,1024),g,a5)
a2=p?r.aM(s.r,0):r
a3=0
case 3:a5=a1.c
g=a1.d
g===$&&A.k()
if(!(a5<g)){m=4
break}g=a1.b
if(((g==null?0:g.length-a5)>=46?a1.V():0)!==33639248){if(p&&s.i8(r)<0)throw A.e(A.aB("zip: central directory is damaged"))
m=4
break}a4=new A.i7()
a4.pB(a1,new A.rl(r),a2,n,q,h,p);++a3
m=5
return a6.b=a4,1
case 5:m=3
break
case 4:if(p&&B.c.B(a3,65536)!==B.c.B(s.e,65536))throw A.e(A.aB("zip: central directory entry count does not match"))
case 1:return 0
case 2:return a6.c=k.at(-1),3}}}},
i8(a){var s,r=this,q=r.a,p=q-20
if(p>=0){a.c=p
if(a.V()===117853008)q=p-56}s=q-r.f
if(s<0||s===r.r)return-1
return r.cU(a,s,33639248)?s:-1},
cU(a,b,c){if(b<0)return!1
a.c=b
return a.gl(0)>=4&&a.V()===c},
nc(a){var s,r,q,p,o,n,m,l,k=this,j=101075792,i=a.c,h=k.a-20
if(h<0)return
s=a.aM(20,h)
if(s.V()!==117853008){a.c=i
return}r=s.V()
q=s.aZ()+A.xP(a,r)
s.V()
p=h-56
if(q<p&&!k.cU(a,q,j)&&k.cU(a,p,j))q=p
if(!k.cU(a,q,j))throw A.e(A.aB("Invalid zip64 end of central directory offset"))
if(a.gl(0)<52){a.c=i
return}a.c=q
if(a.V()!==101075792){a.c=i
return}a.aZ()
a.a0()
a.a0()
a.V()
o=a.V()
a.aZ()
n=a.aZ()
m=a.aZ()
l=a.aZ()
k.c=o
k.e=n
k.f=m
k.r=l
a.c=i},
lQ(a){var s,r,q,p,o,n,m,l,k,j,i,h,g,f=a.b,e=(f==null?0:f.length)-22
f=e
if(typeof f!=="number")return f.bJ()
if(f<0)return-1
s=a.c
try{f=e
if(typeof f!=="number")return f.ce()
r=f-65535
f=e
if(typeof f!=="number")return f.a5()
q=f+4
p=1024
o=-1
for(;;){f=q
i=p
if(typeof f!=="number")return f.ce()
if(typeof i!=="number")return A.ab(i)
n=Math.max(0,f-i)
a.c=A.q(n)
i=q
f=n
if(typeof i!=="number")return i.ce()
if(typeof f!=="number")return A.ab(f)
h=a.aM(i-f,a.gU())
a.aL(a.gU()+h.gl(0))
m=h.X()
l=J.L(m)-4
for(;;){f=l
if(typeof f!=="number")return f.dm()
if(!(f>=0))break
A:{f=!0
if(J.al(m,l)===80){i=l
if(typeof i!=="number")return i.a5()
if(J.al(m,i+1)===75){i=l
if(typeof i!=="number")return i.a5()
if(J.al(m,i+2)===5){f=l
if(typeof f!=="number")return f.a5()
f=J.al(m,f+3)!==6}}}if(f)break A
f=n
i=l
if(typeof f!=="number")return f.a5()
if(typeof i!=="number")return A.ab(i)
k=f+i
f=o
if(typeof f!=="number")return f.bJ()
o=f<0?k:o
i=k
if(typeof i!=="number")return i.a5()
a.c=i+20
j=a.a0()
f=k
if(typeof f!=="number")return f.a5()
i=j
if(typeof i!=="number")return A.ab(i)
g=a.b
g=g==null?0:g.length
if(f+22+i===g)return k}f=l
if(typeof f!=="number")return f.ce()
l=f-1}f=n
i=r
if(typeof f!=="number")return f.cH()
if(typeof i!=="number")return A.ab(i)
if(f<=i){f=o
if(typeof f!=="number")return f.dm()
if(f>=0){f=o
return f}f=p
if(typeof f!=="number")return f.aB()
p=Math.min(f*2,65536)}if(J.H(n,0))break
f=n
if(typeof f!=="number")return f.a5()
q=f+4-1}f=o
return f}finally{a.c=A.q(s)}}}
A.rl.prototype={
$1(a){return A.xP(this.a,a)},
$S:2}
A.ri.prototype={}
A.i6.prototype={
b4(){return"ZipEncryptionMode."+this.b}}
A.ld.prototype={
pA(a7,a8,a9,b0){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3=this,a4=null,a5="zip: local header of ",a6="zip: data descriptor of "
if((a7.c>=0&&a7.gl(0)>=30?a7.V():0)!==67324752){if(b0){s=a3.z.at
throw A.e(A.aB(a5+s+" is damaged"))}r=a3.z
a3.x=r.at
a3.f=r.r
a3.r=r.w
a3.w=r.x
a3.d=r.e
a3.e=r.f
return}a7.a0()
a3.b=a7.a0()
q=a7.a0()
s=B.ah.i(0,q)
a3.c=s==null?B.S:s
a3.d=a7.a0()
a3.e=a7.a0()
a3.f=a7.V()
a3.r=a7.V()
a3.w=a7.V()
p=a7.a0()
o=a7.a0()
if(b0&&p+o>a7.gl(0)){s=a3.z.at
throw A.e(A.aB(a5+s+" is damaged"))}r=a3.z
a7.a9(0,p)
a3.x=r.at
a3.y=a7.ac(o).X()
s=r.w
a3.r=s
n=r.x
a3.w=n
if(b0)n=s>a7.gl(0)
else n=!1
if(n)throw A.e(A.aB("zip: content of "+a3.x+" is truncated"))
a3.ch=(a3.b&1)!==0?B.bs:B.I
a3.cx=a9
a3.ax=a7.ac(s)
if(a3.ch!==B.I&&o>2){s=a3.y
s.toString
m=A.bq(s,B.f,a4,a4)
for(;;){s=m.b
if(!((s==null?0:s.length-m.c)>=4))break
l=m.a0()
k=m.a0()
s=m.b
if(k>(s==null?0:s.length-m.c))break
j=m.aM(k,m.gU())
m.aL(m.gU()+j.gl(0))
if(l===39169&&k>=7){i=j.a0()
j.fw(2)
h=j.P()
g=j.a0()
a3.ch=B.bt
a3.CW=new A.ri(i,h,g)
s=B.ah.i(0,g)
a3.c=s==null?B.S:s}}}s=a3.CW
f=s==null?a4:s.d
if(f==null)f=q
a3.at=B.ah.S(f)?a4:f
if(b0&&(a3.b&8)!==0&&a7.gl(0)<12){s=r.at
throw A.e(A.aB(a6+s+" is damaged"))}if((a3.b&8)!==0&&a7.gl(0)>=12){e=a7.V()
d=A.EV(a3.y)
c=e===134695760
if(c){s=r.r
s=s===e}else s=!1
if(s){b=a7.ft(d?16:8)
s=b.gl(b)
if(s===(d?16:8)){a=d?b.aZ():b.V()
a0=d?b.aZ():b.V()
if(a===a3.r&&a0===a3.w)c=!1}}s=d?16:8
n=c?4:0
if(b0&&a7.gl(0)<s+n){s=r.at
throw A.e(A.aB(a6+s+" is damaged"))}if(c)a3.f=a7.V()
else a3.f=e
a1=d?a7.aZ():a7.V()
a2=d?a7.aZ():a7.V()
s=r.w
if(s===0)a3.r=a1
s=r.x
if(s===0)a3.w=a2}},
lF(){var s,r,q,p=this
if(p.ch!==B.I){r=p.ax
if(r.gl(r)<=0)p.ch=B.I
else{s=p.ax.gU()
try{r=p.ch
if(r===B.bs){r=p.ax
r.toString
p.ax=p.lD(r)}else if(r===B.bt){r=p.ax
r.toString
p.ax=p.lv(r)}}catch(q){p.ax.aL(s)
throw q}p.ch=B.I}}},
lE(a){var s,r,q=this.ax
q.toString
s=q
r=s.gU()
try{if(this.c===B.a9)new A.rt(134217728,null).fg(s,a,!0)
else new A.qD(268435456,268435456).fg(s,a,!0)}finally{s.aL(r)}},
ly(a){var s,r,q,p,o,n,m,l,k,j,i,h,g,f=this,e=f.ax
e.toString
s=e
r=s.gU()
try{J.dx(s,2)
q=s.a0()
p=s.ac(q).X()
if(J.L(p)<5||J.al(p,0)>=225){e=A.aB("Invalid LZMA properties for "+f.x)
throw A.e(e)}o=J.al(p,0)
n=(J.al(p,1)|J.al(p,2)<<8|J.al(p,3)<<16|J.al(p,4)<<24)>>>0
k=A.zs()
e=n
if(typeof e!=="number")return e.bJ()
k.soz(e<4096?4096:n)
j=o
if(typeof j!=="number")return j.B()
j=B.m.B(j,9)
i=o
if(typeof i!=="number")return i.aG()
i=B.c.B(B.m.I(i,9),5)
h=o
if(typeof h!=="number")return h.aG()
k.eb(j,i,B.m.I(h,45),!0)
m=k
m.iW(s,f.w,a)}catch(g){e=A.au(g)
if(e instanceof A.cW)throw g
else{l=e
if(!A.ys(l))throw g
e=A.aB("Invalid LZMA data for "+f.x+": "+A.B(l))
throw A.e(e)}}finally{s.aL(r)}},
gl(a){var s=this.ax
s=s==null?null:s.gl(s)
return s==null?0:s},
dq(){var s={}
s.a=A.bq(new Uint8Array(0),B.f,null,null)
A.fT("zip",!1,!1,new A.ro(s,this,!0))
return s.a},
lV(a){var s,r,q,p,o,n,m,l,k,j=this,i=null
if(j.ax==null)return A.bq(new Uint8Array(0),B.f,i,i)
j.lF()
j.lh()
s=j.c
if(s===B.au){r=j.ax.gU()
s=j.ax
q=s.gl(s)
p=A.lr()
if(q>65536)s=!(j.ax instanceof A.bD)
else s=!0
if(s){o=j.ax.X()
s=j.w
p.b=A.le(new A.lb().op(o,s,!0,!0))}else{a=A.eo(A.JL(j.w,q))
s=j.ax
s.toString
n=j.w
new A.lb().ox(s,a,n,!0,!0)
p.b=A.le(a.b1())}j.ax.aL(r)
return A.bq(p.ic(),B.f,i,i)}else if(s===B.av){m=j.f5()
r=j.ax.gU()
s=A.Dq()
n=j.ax
n.toString
l=j.w
k=s.ou(n,m,l)
p=A.le(m.b1())
j.ax.aL(r)
if(!k)throw A.e(A.aB("Invalid bzip2 data for "+j.x))
return A.bq(p,B.f,i,i)}else if(s===B.aw){m=j.f5()
j.ly(m)
return A.bq(A.le(m.b1()),B.f,i,i)}else if(s===B.a9||s===B.ax){m=j.f5()
s=j.w
A.mw(m,s,new A.rn(j))
return A.bq(A.le(m.b1()),B.f,i,i)}else{s=j.ax
return s.kh(s.gU())}},
f5(){var s=this.w
return A.eo(s>0&&s<32768?s:null)},
p(a){return this.x},
i5(){var s=A.d([null],t.os)
return s},
me(a){var s,r=this.cy
B.a.m(r,0,305419896)
B.a.m(r,1,591751049)
B.a.m(r,2,878082192)
for(r=a.length,s=0;s<r;++s)this.f8(a[s])},
f8(a){var s,r=this.cy
B.a.m(r,0,A.Bu(r[0],a))
s=r[1]+(r[0]&255)>>>0
B.a.m(r,1,s*33797+((s*2056&65535)<<16>>>0)+1>>>0)
B.a.m(r,2,A.Bu(r[2],r[1]>>>24))},
hy(){var s=this.cy[2]&65535|2
return s*(s^1)>>>8&255},
lD(a){var s,r,q,p,o,n,m,l,k=this,j=null,i=k.ax
if(i==null)return A.bq(new Uint8Array(0),B.f,j,j)
s=i.gU()
r=(k.b&8)!==0?k.d>>>8&255:k.f>>>24
i=t.k
q=A.d([],i)
for(p=k.i5(),o=p.length,n=0;n<p.length;p.length===o||(0,A.o)(p),++n){m=p[n]
if(m!=null)q.push(m)}i=A.d([],i)
for(p=q.length,n=0;n<q.length;q.length===p||(0,A.o)(q),++n){m=q[n]
if(k.iz(m,s)===r)i.push(m)}p=i.length
if(p>1){for(n=0;o=i.length,n<o;i.length===p||(0,A.o)(i),++n){l=k.fa(i[n],s)
if(k.i7(l)===k.f){i=new A.bD(B.f)
i.ci(l,B.f,j,j)
return i}}p=o}if(p===0){for(i=q.length,n=0;n<q.length;q.length===i||(0,A.o)(q),++n){l=k.fa(q[n],s)
if(k.i7(l)===k.f){i=new A.bD(B.f)
i.ci(l,B.f,j,j)
return i}}throw A.e(A.Do("zip: wrong or missing password for "+k.x))}return A.bq(k.fa(B.a.gE(i),s),B.f,j,j)},
iz(a,b){var s,r,q,p=this
p.ax.aL(b)
p.me(a)
for(s=0,r=0;r<12;++r,s=q){q=p.ax.P()^p.hy()
p.f8(q)}return s},
fa(a,b){var s,r,q,p,o=this
o.iz(a,b)
s=o.ax
r=s instanceof A.bD?new Uint8Array(A.ak(s.X())):s.X()
for(s=r.length,q=0;q<s;++q){p=r[q]^o.hy()
o.f8(p)
r.$flags&2&&A.f(r)
r[q]=p}return r},
i7(a){var s,r,q=this,p=q.ax,o=q.ch
q.ax=A.bq(a,B.f,null,null)
q.ch=B.I
try{s=A.eN(q.dq().X(),0)
return s}catch(r){return null}finally{q.ax=p
q.ch=o}},
lv(a3){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0=null,a1=a3.gU(),a2=this.CW.c
if(a2===1){s=a3.ac(8).X()
r=16}else if(a2===2){s=a3.ac(12).X()
r=24}else{s=a3.ac(16).X()
r=32}q=a3.ac(2).X()
if(a3.gl(a3)<10){a3.aL(a1)
throw A.e(A.aB("zip: content of "+this.x+" is truncated"))}p=a3.ac(a3.gl(a3)-10)
o=a3.ac(10)
n=new A.eX("password error",a0,a0)
for(a2=this.i5(),m=a2.length,l=p instanceof A.bD,k=r*2,j=k+2,i=0;i<a2.length;a2.length===m||(0,A.o)(a2),++i){h=a2[i]
if(h==null)continue
g=A.Jl(h,s,1000,j)
f=g.length
e=new Uint8Array(A.ak(new Uint8Array(g.subarray(0,A.cl(0,r,f)))))
d=new Uint8Array(A.ak(new Uint8Array(g.subarray(r,A.cl(r,k,f)))))
if(!A.zV(new Uint8Array(g.subarray(k,A.cl(k,j,f))),q))continue
c=l?new Uint8Array(A.ak(p.X())):p.X()
b=A.Dl(e,d,r)
f=c.length
a=b.e
a===$&&A.k()
a.a.bV(c,0,f)
a=b.d
a===$&&A.k()
a.py(c,0,f)
f=new Uint8Array(20)
b.f=f
b.e.cA(f,0)
f=b.f
b.f=new Uint8Array(f.subarray(0,A.cl(0,10,f.length)))
if(!A.zV(o.X(),b.f)){n=new A.h1("macs don't match",a0,a0)
continue}a2=new A.bD(B.f)
a2.ci(c,B.f,a0,a0)
return a2}a3.aL(a1)
throw A.e(n)},
lh(){var s=this.at
if(s!=null)throw A.e(new A.h2("zip: unsupported compression method "+A.B(s)+" for "+this.x,null,null))}}
A.ro.prototype={
$0(){this.a.a=this.b.lV(this.c)
return!0},
$S:12}
A.rn.prototype={
$1(a){this.a.lE(a)
return!0},
$S:18}
A.i7.prototype={
pB(a,b,c,d,e,f,g){var s,r,q,p,o,n,m,l,k,j,i=this,h={}
t.hZ.a(b)
i.a=a.a0()
a.a0()
i.c=a.a0()
a.a0()
i.e=a.a0()
i.f=a.a0()
i.r=a.V()
i.w=a.V()
i.x=a.V()
s=a.a0()
r=a.a0()
q=a.a0()
i.y=a.a0()
a.a0()
i.Q=a.V()
i.as=a.V()
if(g&&s+r+q>a.gl(0))throw A.e(A.aB("zip: central directory header is damaged"))
p=a.ac(s).X()
i.at=A.JM(p,i.c,d)
h.a=null
if(r>0){o=a.ac(r).X()
i.ax=o
if(r>=4){n=A.bq(o,B.f,null,null)
for(;;){o=n.b
if(!((o==null?0:o.length-n.c)>=4))break
m=n.a0()
l=n.a0()
k=n.aM(l,n.gU())
n.aL(n.gU()+k.gl(0))
if(m===1){if(l>=8&&i.x===4294967295){i.x=k.aZ()
l-=8}if(l>=8&&i.w===4294967295){i.w=k.aZ()
l-=8}if(l>=8&&i.as===4294967295){i.as=k.aZ()
l-=8}if(l>=4&&i.y===65535)i.y=k.V()}else if(m===28789)h.a=A.JN(p,k)}}}o=i.as
j=b.$1(i.y)
if(typeof j!=="number")return A.ab(j)
i.as=o+j
if(q>0)i.ay=a.fw(q)
if(f!==0)o=i.hW(c,i.as,p)>i.hW(c,i.as+f,p)
else o=!1
if(o){if(g)throw A.e(A.aB("zip: central directory is damaged"))
f=0}i.as+=f
i.CW=new A.rm(h,i,c,e,g,d)
o=h.a
if(o!=null)i.at=o},
hW(a,b,c){var s,r,q,p,o,n
if(b<0)return 0
a.c=b
if(a.gl(0)<30||a.V()!==67324752)return 0
a.a9(0,22)
s=a.a0()
r=c.length
if(s!==r||a.gl(0)<2+s)return 1
a.a9(0,2)
q=a.ac(s).X()
for(p=q.length,o=0;o<s;++o){if(!(o<p))return A.a(q,o)
n=q[o]
if(!(o<r))return A.a(c,o)
if(n!==c[o])return 1}return 2},
p(a){return this.at}}
A.rm.prototype={
$0(){var s,r=this,q=r.c,p=q.c,o=r.b
q.c=o.as
try{s=new A.ld(B.S,o,B.I,A.d([0,0,0],t.t))
s.pA(q,r.f,r.d,r.e)
o.ch=s}finally{q.c=A.q(p)}q=r.a.a
if(q!=null)o.ch.x=q},
$S:0}
A.lc.prototype={
d0(a){var s=null
return this.ow(A.bq(t.L.a(a),B.f,s,s),s,s,s,!1)},
ow(a,b,c,d,e){var s=!1,r=new A.jf(A.d([],t.gE),A.w(t.N,t.S)),q=a.a
a.a=B.f
try{A.fT("zip",!1,s,new A.rj(this,a,r,!1,s,c,b))}finally{a.sdY(q)}return r},
lu(a,a0,a1,a2,a3,a4){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d=null,c=A.d([],t.vE),b=new A.rk(c)
this.a=b
B.a.F(c,b.j7(a,d,a3,!1))
s=this.a.w
if(J.L(s)!==0)try{B.j.a3(new A.bM(s))}catch(q){if(t.d.b(A.au(q)))a0.se_(s)
else throw q}for(c=this.a.x,b=c.length,p=0;p<c.length;c.length===b||(0,A.o)(c),++p){o=c[p]
n=o.CW
if(n!=null){n.$0()
o.CW=null}m=o.ch
l=o.Q
m.as=m.Q=!1
k=l>>>16
j=m.x
i=!0
if(!B.b.aD(j,"/"))if(!B.b.aD(j,"\\")){h=o.a>>>8
if(!(h===0&&(l&16)!==0))h=h===3&&(k&61440)===16384
else h=i
i=h}r=i?new A.aX(j,493,B.c.I(Date.now(),1000),!1):A.yZ(j,m.w,m)
a0.j(0,r)
if(k!==0)r.b=k
if(o.a>>>8===3)if((r.b&61440)===40960){g=A.yZ(j,m.w,m)
if(g.ay==null)g.fh()
j=g.ay
if(j==null)f=d
else{j=j.a
f=new A.bD(B.f)
f.ci(j,B.f,d,d)}e=f==null?d:f.X()
if(e!=null){j=new A.bD(B.f)
j.ci(e,B.f,d,d)
j.fw(e.length)
r.toString}}j=m.z.ax
j=A.Bc(j)
if((j==null?A.Bc(m.y):j)==null){j=m.e
h=m.d
B.c.I(A.DB((j>>>9&127)+1980,j>>>5&15,j&31,h>>>11&31,h>>>5&63,h<<1&62).a,1000)}}}}
A.rj.prototype={
$0(){var s=this
s.a.lu(s.b,s.c,s.d,s.e,s.f,s.r)
return!0},
$S:12}
A.th.prototype={
d1(a,b,c,d,e){var s,r,q,p=!1,o=a.a
a.a=B.f
r=p
s=r
try{q=A.fT("gzip",!1,p,new A.ti(this,a,b,!1,!1,s))
return q}finally{a.sdY(o)}},
l_(a,b,c,d,e){var s,r,q,p,o,n=0
for(;;){s=a.c
r=a.d
r===$&&A.k()
if(!(s<r))break
if(!this.n7(a,e)){if(n!==0)return!1
a.c=s
return B.by.ov(a,b,!1,!1)}q=b.gl(b)
p=new A.jM(a,b,!0)
p.ii(null)
p.hN()
if(!p.f)return!1
s=a.b
if((s==null?0:s.length-a.c)<8)return!1
a.V()
o=a.V()
b.bC()
if(B.c.B(b.gl(b)-q,4294967296)!==o)return!1;++n}return n!==0},
n7(a,b){var s,r,q,p,o,n,m,l,k,j,i
if(a.gl(0)<10)return!1
s=a.c
if(a.a0()!==35615)return!1
if(a.P()!==8)return!1
r=a.P()
if(b&&(r&224)!==0)return!1
a.V()
a.P()
a.P()
if((r&4)!==0){if(a.gl(0)<2)return!1
q=a.a0()
if(a.gl(0)<q)return!1
a.ac(q)}if((r&8)!==0)if(!this.ik(a))return!1
if((r&16)!==0)if(!this.ik(a))return!1
if((r&2)!==0){if(a.gl(0)<2)return!1
if(b){p=a.a0()
o=a.aM(a.c-s-2,s)
n=0
for(;;){m=o.c
l=o.d
l===$&&A.k()
if(!(m<l))break
l=o.b
k=l==null
if((k?0:l.length-m)<8192)j=k?0:l.length-m
else j=8192
i=o.aM(j,o.gU())
o.aL(o.gU()+i.gl(0))
n=A.eN(i.X(),n)}if((n&65535)!==p)throw A.e(A.Dn("Invalid gzip header checksum"))}else a.a0()}return!0},
ik(a){var s,r
for(;;){s=a.c
r=a.d
r===$&&A.k()
if(!(s<r))break
r=a.b
r.toString
a.c=s+1
if(!(s>=0&&s<r.length))return A.a(r,s)
if(r[s]===0)return!0}return!1}}
A.ti.prototype={
$0(){var s=this
return s.a.l_(s.b,s.c,s.d,s.e,s.f)},
$S:12}
A.nC.prototype={
kA(a1,a2){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a=this,a0=a1.length
for(s=0;s<a0;++s){r=a1[s]
if(r>a.b)a.b=r
if(r<a.c)a.c=r}r=a.b
if(r>15)throw A.e(B.ce)
q=r+1
p=new Uint16Array(q)
for(o=0;o<a0;++o){n=a1[o]
if(n!==0){if(!(n>=0&&n<q))return A.a(p,n)
m=p[n]
if(!(n<q))return A.a(p,n)
p[n]=m+1}}for(l=1,k=1;k<=r;++k){l=(l<<1>>>0)-p[k]
if(l<0)throw A.e(B.cF)}if(l>0)q=r>(a2?0:1)
else q=!1
if(q)throw A.e(B.cu)
j=B.c.al(1,r)
r=a.a=new Uint32Array(j)
for(q=a.b,m=a1.length,i=1,h=0,g=2;i<=q;){for(f=i<<16,s=0;s<a0;++s){if(!(s<m))return A.a(a1,s)
if(a1[s]===i){for(e=h,d=0,c=0;c<i;++c){d=(d<<1|e&1)>>>0
e=e>>>1}for(b=(f|s)>>>0,c=d;c<j;c+=g){if(!(c>=0&&c<j))return A.a(r,c)
r[c]=b}++h}}++i
h=h<<1>>>0
g=g<<1>>>0}}}
A.rg.prototype={}
A.u3.prototype={
d1(a,b,c,d,e){var s,r=d===!0,q=a.a
a.a=B.M
try{s=A.fT("zlib",!1,r,new A.u4(this,a,b,!1,c))
return s}finally{a.sdY(q)}},
ov(a,b,c,d){return this.d1(a,b,c,null,d)},
l0(a,b,c,d){var s,r,q,p,o,n,m,l,k,j,i,h=null
if(a.gan())return!1
A:{s=h
if(!a.gan()){r=d?this.a:h
q=!d
if(q){if(a.gl(a)<2)return!1
p=a.P()
o=a.P()
if((p&15)!==8)return!1
if(p>>>4>7)return!1
if(B.c.B(p*256+o,31)!==0)return!1
if((o>>>5&1)!==0){if(a.gl(a)<4)return!1
n=a.V()
r=this.a
A.l(A.aB("zlib stream needs a preset dictionary"))
if(A.IK(r)!==n)A.l(A.aB("zlib stream needs another preset dictionary"))}}m=b instanceof A.db&&b.b===0
n=m?b:h
l=h
if(a instanceof A.bD){k=a.b
k=k==null?0:k.length-a.c
if(k>=0&&k<8192)l=k<16?64:k*4}if(n==null){n=l==null?32768:l
n=new A.db(new Uint8Array(n),B.f)}j=new A.jM(a,n,!0)
j.ii(r)
j.hN()
i=j.c.b1()
if(m){if(!j.f)return!1
if(q){if(a.gl(a)<4)return!1
a.V()}break A}if(!j.f){b.av(i)
return!1}if(q){if(a.gl(a)<4){b.av(i)
return!1}a.V()}s=i
break A}}if(s!=null)b.av(s)
return!0}}
A.u4.prototype={
$0(){var s=this
return s.a.l0(s.b,s.c,s.d,s.e)},
$S:12}
A.jM.prototype={
ii(a){return},
lt(a,b){var s,r,q=this,p=q.r,o=q.c,n=a-(o.gl(o)-q.w)
if(p==null||a<1||n>p.length)return!1
s=p.length-n
r=b<n?b:n
q.c.av(A.aj(p,s,s+r))
if(b>r)q.c.dl(a,b-r)
return!0},
gbr(){var s=this.a
if(s==null)return s
s.gan()
return this.a},
hN(){var s,r=this
r.y=r.x=0
if(r.gbr()==null)return
s=r.c
if(!(s instanceof A.db)){r.d=s
r.c=A.eo(32768)
r.w=0}try{while(!r.gbr().gan()){if(!r.mQ())return
r.hz(32768)}}finally{r.hz(0)
r.c=s
r.d=null}},
hz(a){var s,r,q,p,o=this.d
if(o==null)return
s=t.so.a(this.c)
r=s.b-a
if(r<(a===0?1:1048576))return
q=s.b1()
o.av(A.aj(q,0,r))
p=A.eo(2097152)
p.av(A.aj(q,r,null))
this.c=p},
mQ(){var s,r,q=this,p=q.gbr()
if(p==null||p.gan())return!1
s=q.b5(3)
r=(s&1)===0
switch(B.c.K(s,1)){case 0:if(q.mS()===-1)return!1
break
case 1:if(q.hs($.C5(),$.C4())===-1)return!1
break
case 2:if(q.mR()===-1)return!1
break
default:return!1}if(!r)q.f=!0
return r},
b5(a){var s,r,q,p,o=this
if(a===0)return 0
while(s=o.y,s<a){if(o.gbr().gan())return-1
r=o.gbr().P()
s=o.x
q=o.y
o.x=(s|B.c.al(r,q))>>>0
o.y=q+8}q=o.x
p=B.c.ai(1,a)
o.x=B.c.dR(q,a)
o.y=s-a
return(q&p-1)>>>0},
eW(a){var s,r,q,p,o,n,m=this,l=a.a
l===$&&A.k()
s=a.b
while(m.y<s){if(m.gbr().gan())break
r=m.gbr().P()
q=m.x
p=m.y
m.x=(q|B.c.al(r,p))>>>0
m.y=p+8}q=m.x
p=(q&B.c.al(1,s)-1)>>>0
if(!(p<l.length))return A.a(l,p)
o=l[p]
n=o>>>16
if(n===0||n>m.y)return-1
m.x=B.c.dR(q,n)
m.y-=n
return o&65535},
mS(){var s,r,q,p=this
p.y=p.x=0
s=p.b5(16)
if(s!==(p.b5(16)^65535)>>>0)return-1
r=p.gbr()
if(s>r.gl(r))return-1
q=p.gbr().ac(s)
p.c.eh(q)
return 0},
mR(){var s,r,q,p,o,n,m,l,k,j,i,h,g=this,f=g.b5(5)
if(f===-1)return-1
f+=257
if(f>286)return-1
s=g.b5(5)
if(s===-1)return-1;++s
if(s>32)return-1
r=g.b5(4)
if(r===-1)return-1
r+=4
if(r>19)return-1
q=new Uint8Array(19)
for(p=0;p<r;++p){o=g.b5(3)
if(o===-1)return-1
n=B.ec[p]
if(!(n<19))return A.a(q,n)
q[n]=o}m=g.hP(q,!0)
if(m==null)return-1
n=f+s
l=new Uint8Array(n)
k=J.cU(B.d.gA(l),0,f)
j=J.cU(B.d.gA(l),f,s)
if(g.md(n,m,l)===-1)return-1
i=g.hO(k)
n=i==null
h=n?null:g.hO(j)
if(n||h==null)return-1
return g.hs(i,h)},
hP(a,b){var s,r
t.L.a(a)
try{s=A.xo(a,b)
return s}catch(r){if(t.d.b(A.au(r)))throw r
else throw r}},
hO(a){return this.hP(a,!1)},
hs(a,b){var s,r,q,p,o,n,m,l,k=this
for(;;){s=k.eW(a)
if(s<0||s>285)return-1
if(s===256)break
if(s<256){k.c.bH(s&255)
continue}r=s-257
if(!(r>=0&&r<31))return A.a(B.b1,r)
q=k.b5(B.b1[r])
if(q<0)return-1
if(!(r<29))return A.a(B.b_,r)
p=B.b_[r]+q
o=k.eW(b)
if(o<0||o>29)return-1
if(!(o>=0&&o<30))return A.a(B.aT,o)
n=k.b5(B.aT[o])
if(n<0)return-1
m=B.eg[o]+n
if(m>=1){l=k.c
l=m>l.gl(l)-k.w}else l=!0
if(l){if(!k.lt(m,p))return-1
continue}k.c.dl(m,p)}while(l=k.y,l>=8){k.y=l-8
k.gbr().pH()}return 0},
md(a,b,c){var s,r,q,p,o,n,m,l,k=this
for(s=0,r=0;r<a;){q=k.eW(b)
if(q===-1)return-1
p=0
switch(q){case 16:if(r===0)return-1
o=k.b5(2)
if(o===-1)return-1
o+=3
if(r+o>a)return-1
for(n=c.$flags|0;m=o-1,o>0;o=m,r=l){l=r+1
n&2&&A.f(c)
if(!(r>=0&&r<c.length))return A.a(c,r)
c[r]=s}break
case 17:o=k.b5(3)
if(o===-1)return-1
o+=3
if(r+o>a)return-1
for(n=c.$flags|0;m=o-1,o>0;o=m,r=l){l=r+1
n&2&&A.f(c)
if(!(r>=0&&r<c.length))return A.a(c,r)
c[r]=0}s=p
break
case 18:o=k.b5(7)
if(o===-1)return-1
o+=11
if(r+o>a)return-1
for(n=c.$flags|0;m=o-1,o>0;o=m,r=l){l=r+1
n&2&&A.f(c)
if(!(r>=0&&r<c.length))return A.a(c,r)
c[r]=0}s=p
break
default:if(q<0||q>15)return-1
l=r+1
c.$flags&2&&A.f(c)
if(!(r>=0&&r<c.length))return A.a(c,r)
c[r]=q
r=l
s=q
break}}return 0}}
A.lb.prototype={
op(a,b,c,d){var s,r,q=null
t.L.a(a)
if(b==null){s=A.BV(q)
r=A.eo(A.By(a.length))
s.d1(A.bq(a,B.M,q,q),r,!0,!0,!1)
return r.b1()}r=A.eo(b<32768?b:q)
this.iV(A.bq(a,B.f,q,q),r,b,!0,!0,!1)
return r.b1()},
iV(a,b,c,d,e,f){return A.mw(b,c,new A.rh(this,a,!1,!0,!0))},
ox(a,b,c,d,e){return this.iV(a,b,c,d,e,!1)}}
A.rh.prototype={
$1(a){var s=this
return A.BV(null).d1(s.b,a,s.d,s.e,s.c)},
$S:18}
A.i8.prototype={
gjf(){var s=this
return!s.r&&s.c===s.e&&s.b===s.w},
ek(a,b,c){var s,r,q,p,o,n,m,l,k=this
if(c>0)s=b+c>a.length
else s=!0
if(s)return!1
s=b+c
r=s-1
q=a.length
if(!(r>=0&&r<q))return A.a(a,r)
p=a[r]
if(p===0)return!1
r=A.aN(a,0,null)
k.d=r
k.e=b
k.f=s
k.r=!1
if(c>=4){s-=4
k.c=s
k.a=r.getUint32(s,!0)
k.w=32}else{k.c=b
for(o=c-1,n=0;o>=0;--o){s=b+o
if(!(s<q))return A.a(a,s)
n=(n<<8|a[s])>>>0}k.a=B.c.ai(n,4-c<<3>>>0)
k.w=c<<3>>>0}if(p>=16){m=p>>>4
l=4}else{m=p
l=0}if(m>=4){m=m>>>2
l+=2}k.b=8-(m>=2?l+1:l)
return!0},
pw(a){return B.c.dt(B.c.al(this.a,this.b),32-a)},
au(a){var s
if(a===0)return 0
s=this.pw(a)
this.b+=a
return s},
fz(){var s,r,q=this,p=q.b,o=q.w
if(p>o){q.r=!0
q.b=o
return}o=q.c
s=q.e
if(o===s)return
r=o-B.c.K(p,3)
if(r<s){q.b=p-(o-s<<3>>>0)
q.c=s
p=s}else{q.c=r
q.b=p&7
p=r}q.a=q.d.getUint32(p,!0)}}
A.lk.prototype={
fd(a5,a6,a7,a8,a9){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2=this,a3=B.c.ai(1,a9),a4=$.yQ()
if(!(a6<3))return A.a(a4,a6)
s=a4[a6]
r=$.yR()[a6]
q=$.yP()
a4=a2.e
p=a2.f
A.BW(a7,a8,a3,a4,p)
for(o=p.$flags|0,n=a2.x,m=n.$flags|0,l=a2.y,k=l.$flags|0,j=a2.z,i=r.length,h=j.$flags|0,g=a2.Q,f=s.length,e=g.$flags|0,d=0;d<a3;++d){if(!(d<512))return A.a(a4,d)
c=a4[d]
if(!(c<53))return A.a(p,c)
b=p[c]
o&2&&A.f(p)
p[c]=b+1
if(!(b>=0&&b<2048))return A.a(q,b)
a=a9-q[b]
a0=a5+d
a1=B.c.al(b,a)
m&2&&A.f(n)
if(!(a0<1440))return A.a(n,a0)
n[a0]=a5+a1-a3
k&2&&A.f(l)
l[a0]=a
if(!(c<i))return A.a(r,c)
a1=r[c]
h&2&&A.f(j)
j[a0]=a1
if(!(c<f))return A.a(s,c)
a1=s[c]
e&2&&A.f(g)
g[a0]=a1}},
by(){var s=this,r=s.at,q=B.c.K(r,3),p=s.as,o=p-q,n=s.ay
if(o<n){s.at=r-(p-n<<3>>>0)
s.as=n
r=n}else{s.as=o
s.at=r&7
r=o}s.ax=s.ch.getUint32(r,!0)},
bh(a){var s,r,q
if(a===0)return 0
s=this.ax
r=this.at
q=B.c.dt(B.c.al(s,r),32-a)
this.at=r+a
return q},
nz(a){var s,r=this
if(a<=24)return r.bh(a)
s=r.bh(a-24)
r.by()
return s*16777216+r.bh(24)},
jE(b6,b7,b8,b9,c0,c1,c2,c3,c4){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3=this,a4="Sequences ran past the block",a5=a3.x,a6=a3.y,a7=a3.z,a8=a3.Q,a9=A.aN(c1.c,0,null),b0=c1.r,b1=c0.c,b2=c1.e+c4,b3=b2+64,b4=b8+b9,b5=b4-1
if(!(b5>=0&&b5<b6.length))return A.a(b6,b5)
s=b6[b5]
if(s===0)throw A.e(A.bx("Bitstream ends in a zero byte"))
if(b9>=4){a3.ay=b8
r=32}else{a3.ay=b4-4
r=b9<<3>>>0}a3.ch=b7
b4-=4
a3.as=b4
a3.ax=b7.getUint32(b4,!0)
a3.at=8-(B.c.gcZ(s)-1)
b4=a3.a
b5=a3.b
q=b4[0]+a3.bh(b5[0])
a3.by()
p=b4[1]+a3.bh(b5[1])
a3.by()
o=b4[2]+a3.bh(b5[2])
n=c2[0]
m=c2[1]
l=c2[2]
k=c1.e
for(b4=a9.$flags|0,b5=b0!==0,j=c3,i=b3;j>0;--j){a3.by()
if(!(p>=0&&p<1440))return A.a(a8,p)
h=a8[p]+a3.nz(a7[p])
a3.by()
if(!(o>=0&&o<1440))return A.a(a8,o)
g=a8[o]+a3.bh(a7[o])
a3.by()
if(!(q>=0&&q<1440))return A.a(a8,q)
f=a8[q]+a3.bh(a7[q])
if(j!==1){a3.by()
q=a5[q]+a3.bh(a6[q])
a3.by()
o=a5[o]+a3.bh(a6[o])
a3.by()
p=a5[p]+a3.bh(a6[p])}if(h>3){e=h-3
l=m
m=n
n=e}else{d=f===0?h+1:h
if(d===1)e=n
else{if(d===2){e=m
c=e}else{if(d===3){e=l
c=e}else{e=n-1
if(e===0)throw A.e(A.bx("Repeat offset underflows"))
c=e}l=m}m=n
n=c}}b=k+f
a=b+g
if(a>b2)throw A.e(A.bx(a4))
A.A7(a9,k,i,f)
i+=f
a0=b-e
if(a0<0){a0+=b0
if(!b5||a0<=b)throw A.e(A.bx("Match offset "+e+" reaches before the start of the output"))
k=A.EY(c1.c,b,a0,g,b0)
continue}if(e>=8){A.A7(a9,b,a0,g)
k=a}else for(k=b;k<a;a0=a1,k=b){b=k+1
a1=a0+1
a2=a9.getUint8(a0)
b4&2&&A.f(a9,9)
a9.setUint8(k,a2)}}if(k>b2||i>b3+b1)throw A.e(A.bx(a4))
if(a3.as!==a3.ay||a3.at!==r)throw A.e(A.bx("Sequence bitstream was not fully consumed"))
b4=k+(b3+b1-i)
if(b4>b2)throw A.e(A.bx("Block output is larger than a block"))
b5=c1.c
B.d.N(b5,k,b4,b5,i)
c2.$flags&2&&A.f(c2)
if(0>=3)return A.a(c2,0)
c2[0]=n
if(1>=3)return A.a(c2,1)
c2[1]=m
if(2>=3)return A.a(c2,2)
c2[2]=l
return b4}}
A.lf.prototype={
p(a){return"ZstdBlockException: "+this.a}}
A.rs.prototype={
om(a,b,c,d,e,f,g,h){var s,r,q,p,o,n,m,l
if(b+3>c)A.FZ()
s=a.length
if(!(b<s))return A.a(a,b)
r=a[b]
q=b+1
if(!(q<s))return A.a(a,q)
q=a[q]
p=b+2
if(!(p<s))return A.a(a,p)
o=r|q<<8|a[p]<<16
this.c=(o&1)!==0
n=o>>>1&3
m=o>>>3
c=h+(n===1?1:m)
if(m>f)A.G0(m)
switch(n){case 0:if(h+m>c)A.Hd()
d.da(m)
l=d.e
s=l+m
B.d.N(d.c,l,s,g,h)
d.e=s
return 3+m
case 1:if(h>=c)A.Hp()
d.da(m)
l=d.e
s=d.c
r=l+m
if(!(h<g.length))return A.a(g,h)
B.d.R(s,l,r,g[h])
d.e=r
return 4
case 2:s=h+m
if(s>c)A.Gb()
d.da(f*2+128)
r=this.a
this.b.ol(g,h+r.oj(g,h,s,f,d.c,d.e+f+64),s,r,d,e,f)
return 3+m
default:A.Ho()}}}
A.xQ.prototype={}
A.lg.prototype={
p(a){return"ZstdFrameException: "+this.a}}
A.rx.prototype={}
A.rw.prototype={
on(a1,a2,a3,a4,a5,a6){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a=this.a,a0=a.a
a0.w=!1
a0.c=0
s=a.b
r=s.c
r.$flags&2&&A.f(r)
r[0]=0
r[1]=0
r[2]=0
a.c=!1
r=a5==null
if(!r&&a5.e){q=a0.d
p=a5.f
B.p.a6(q.a,0,p.a)
q.b=p.b
a0.w=!0
s.pn(a5)}a0=this.b
s=r?null:a5.d
B.n.a6(a0,0,s==null?$.CT():s)
o=a3.b
s=o<131072
n=s?o:131072
m=(s?o:131072)*2+128
a2.x=m
l=a2.gl(0)
k=a3.c
s=a6.length
if(0>=s)return A.a(a6,0)
if(1>=s)return A.a(a6,1)
j=a2.b
r=k!=null
for(;;){A.xR(a1,a6,0,3,"Block header is truncated")
q=a6[0]
p=a6[1]
if(2>=s)return A.a(a6,2)
i=q|p<<8|a6[2]<<16
h=i>>>3
g=(i>>>1&3)===1?1:h
if(h>n)throw A.e(A.bA("Block of "+h+" bytes is above the "+n+" its frame allows"))
f=a1.jQ(g)
if(f==null){A.xR(a1,a6,3,g,"Block is truncated")
f=a6
e=3}else e=0
a2.da(m)
d=a2.e
a.om(a6,0,3,a2,a0,n,f,e)
q=a2.f
p=a2.e
c=a2.w
b=q+p-c-l
if(r&&b>k){a2.e=d
if(r&&b!==k)A.l(A.bA("Frame produced "+b+" bytes against the "+A.B(k)+" it declared"))
q=d}else q=p
if(a2.z){d=a2.y
d=d>c?d:c
if(q>d)a2.eF(j,d,q)
a2.y=a2.e}if(a.c)break}A.EW(a2.gl(0)-l,a3)
if(a3.e){A.xR(a1,a6,0,4,"Content checksum is truncated")
if(2>=s)return A.a(a6,2)
if(3>=s)return A.a(a6,3)}}}
A.rz.prototype={}
A.ry.prototype={}
A.lh.prototype={
p(a){return"ZstdFseException: "+this.a}}
A.rB.prototype={}
A.li.prototype={
p(a){return"ZstdHuffmanException: "+this.a}}
A.rA.prototype={}
A.lj.prototype={
p(a){return"ZstdLiteralsException: "+this.a}}
A.rC.prototype={
oj(a,b,c,d,e,f){var s,r,q=this
q.a=e
q.b=f
if(b>=c)A.GY()
if(!(b<a.length))return A.a(a,b)
s=a[b]
r=s&3
if(r===0||r===1)return q.lz(a,b,c,d,r,s)
return q.lw(a,b,c,d,r,s)},
lz(a,b,c,d,e,f){var s,r,q,p,o,n,m=this,l=f>>>2&3
if((l&1)===0){s=f>>>3
r=1}else if(l===1){if(b+2>c)A.yb()
q=b+1
if(!(q<a.length))return A.a(a,q)
s=(f>>>4|a[q]<<4)>>>0
r=2}else{if(b+3>c)A.yb()
q=b+1
p=a.length
if(!(q<p))return A.a(a,q)
q=a[q]
o=b+2
if(!(o<p))return A.a(a,o)
s=(f>>>4|q<<4|a[o]<<12)>>>0
r=3}if(s>d)A.AR()
n=b+r
if(e===1){if(n>=c)A.Hq()
q=m.a
p=m.b
if(!(n<a.length))return A.a(a,n)
B.d.R(q,p,p+s,a[n])
m.c=s
return r+1}if(n+s>c)A.He()
q=m.a
p=m.b
B.d.N(q,p,p+s,a,n)
m.c=s
return r+s},
lw(a0,a1,a2,a3,a4,a5){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b=this,a=a5>>>2&3
if(a<=1){s=10
r=3}else if(a===2){s=14
r=4}else{s=18
r=5}q=a1+r
if(q>a2)A.yb()
for(p=r-1,o=a0.length,n=0;p>=0;--p){m=a1+p
if(!(m<o))return A.a(a0,m)
n=n*256+a0[m]}l=B.c.ai(1,s)-1
k=(B.c.I(n,16)&l)>>>0
j=(B.c.aG(n,B.c.ai(1,4+s))&l)>>>0
if(k>a3)A.AR()
if(j===0||q+j>a2)A.Ga()
i=q+j
if(a4===2){q+=A.Jo(a0,q,i,b.d,b.e)
b.w=!0}else if(!b.w)A.HS()
h=i-q
if(h<=0)A.GX()
if(a===0)A.Bn(b.d,a0,q,h,b.a,b.b,k)
else{if(h<10)A.Gp()
if(k<6)A.Gq()
if(!(q<o))return A.a(a0,q)
m=a0[q]
g=q+1
if(!(g<o))return A.a(a0,g)
f=(m|a0[g]<<8)>>>0
g=q+2
if(!(g<o))return A.a(a0,g)
g=a0[g]
m=q+3
if(!(m<o))return A.a(a0,m)
e=(g|a0[m]<<8)>>>0
m=q+4
if(!(m<o))return A.a(a0,m)
m=a0[m]
g=q+5
if(!(g<o))return A.a(a0,g)
d=(m|a0[g]<<8)>>>0
if(f===0||e===0||d===0)A.GU()
c=6+f+e+d
if(c>=h)A.GV()
o=b.f
o.$flags&2&&A.f(o)
o[0]=q+6
o[1]=o[0]+f
o[2]=o[1]+e
o[3]=o[2]+d
m=b.r
m.$flags&2&&A.f(m)
m[0]=f
m[1]=e
m[2]=d
m[3]=h-c
A.Iq(b.d,a0,o,m,b.a,b.b,k,k+3>>>2)}b.c=k
return r+j},
gl(a){return this.c}}
A.ll.prototype={
p(a){return"ZstdSequencesException: "+this.a}}
A.rD.prototype={
gpt(){var s=this.r
if(s===$)s=this.r=new Uint8Array(8)
return s},
pn(a){var s,r,q,p,o,n,m,l,k,j,i,h,g,f=this
for(s=a.w,r=a.x,q=a.y,p=f.a,o=p.$flags|0,n=f.b,m=n.$flags|0,l=f.c,k=l.$flags|0,j=0;j<3;++j){i=B.T[j]
if(!(j<s.length))return A.a(s,j)
h=s[j]
if(!(j<r.length))return A.a(r,j)
g=r[j]
if(!(j<q.length))return A.a(q,j)
f.fd(i,j,h,g,q[j])
g=B.T[j]
o&2&&A.f(p)
p[j]=g
if(!(j<q.length))return A.a(q,j)
g=q[j]
m&2&&A.f(n)
n[j]=g
k&2&&A.f(l)
l[j]=2}},
ol(a,b,c,a0,a1,a2,a3){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d=this
if(b>=c)A.Hx()
s=b
m=B.d.i(a,s)
r=null
if(m<128){r=m
l=s
if(typeof l!=="number")return l.a5()
s=l+1}else if(m<255){l=s
if(typeof l!=="number")return l.a5()
if(l+2>c)A.B2()
l=s
if(typeof l!=="number")return l.a5();++l
if(l>>>0!==l||l>=a.length)return A.a(a,l)
r=(m-128<<8>>>0)+a[l]
l=s
if(typeof l!=="number")return l.a5()
s=l+2}else{l=s
if(typeof l!=="number")return l.a5()
if(l+3>c)A.B2()
l=s
if(typeof l!=="number")return l.a5();++l
k=a.length
if(l>>>0!==l||l>=k)return A.a(a,l)
l=a[l]
j=s
if(typeof j!=="number")return j.a5()
j+=2
if(j>>>0!==j||j>=k)return A.a(a,j)
r=l+(a[j]<<8>>>0)+32512
j=s
if(typeof j!=="number")return j.a5()
s=j+3}if(J.H(r,0)){if(!J.H(s,c))A.Gn()
i=a0.c
if(i>a3)A.G_()
s=a1.e
l=a1.c
k=s+i
B.d.N(l,s,k,l,s+a3+64)
a1.e=k
return}l=s
if(typeof l!=="number")return l.dm()
if(l>=c)A.Gd()
h=B.d.i(a,s)
l=s
if(typeof l!=="number")return l.a5()
s=l+1
if((h&3)!==0)A.Hn()
l=s
k=d.eZ(a,s,c,0,h>>>6&3)
if(typeof l!=="number")return l.a5()
s=l+k
k=s
l=d.eZ(a,s,c,1,h>>>4&3)
if(typeof k!=="number")return k.a5()
s=k+l
l=s
k=d.eZ(a,s,c,2,h>>>2&3)
if(typeof l!=="number")return l.a5()
s=l+k
k=s
if(typeof k!=="number")return A.ab(k)
q=c-k
l=q
if(typeof l!=="number")return l.cH()
if(l<=0)A.Hw()
p=null
o=4
try{l=q
k=o
if(typeof l!=="number")return l.dm()
if(typeof k!=="number")return A.ab(k)
if(l>=k)p=d.jE(a,A.aN(a,0,null),s,q,a0,a1,a2,r,a3)
else{l=d.gpt()
B.d.R(l,0,o,0)
k=o
j=q
if(typeof k!=="number")return k.a5()
if(typeof j!=="number")return A.ab(j)
B.d.N(l,o,k+j,a,s)
g=d.w
if(g===$){f=A.aN(l,0,null)
d.w!==$&&A.bp()
d.w=f
g=f}p=d.jE(l,g,o,q,a0,a1,a2,r,a3)}}catch(e){l=A.au(e)
if(t.qq.b(l)){n=l
A.H6(n)}else throw e}a1.sU(p)},
eZ(a,b,c,d,e){var s,r,q,p,o,n=this
if(!(d<3))return A.a(B.T,d)
s=B.T[d]
switch(e){case 0:r=n.a
q=B.d9[d]
r.$flags&2&&A.f(r)
r[d]=q
q=n.b
r=B.dl[d]
q.$flags&2&&A.f(q)
q[d]=r
r=n.c
r.$flags&2&&A.f(r)
r[d]=1
return 0
case 1:if(b>=c)A.Hs()
if(!(b<a.length))return A.a(a,b)
p=a[b]
if(p>B.aE[d])A.Hr(p)
r=n.x
r.$flags&2&&A.f(r)
if(!(s<1440))return A.a(r,s)
r[s]=s
r=n.y
r.$flags&2&&A.f(r)
r[s]=0
r=n.z
q=$.yR()[d]
if(!(p<q.length))return A.a(q,p)
q=q[p]
r.$flags&2&&A.f(r)
r[s]=q
q=n.Q
r=$.yQ()[d]
if(!(p<r.length))return A.a(r,p)
r=r[p]
q.$flags&2&&A.f(q)
q[s]=r
r=n.a
r.$flags&2&&A.f(r)
r[d]=s
r=n.b
r.$flags&2&&A.f(r)
r[d]=0
r=n.c
r.$flags&2&&A.f(r)
r[d]=2
return 1
case 2:r=n.d
o=A.BJ(a,b,c,r,B.aE[d],B.ds[d])
q=o.c
n.fd(s,d,r,o.b,q)
r=n.a
r.$flags&2&&A.f(r)
r[d]=s
r=n.b
r.$flags&2&&A.f(r)
r[d]=q
q=n.c
q.$flags&2&&A.f(q)
q[d]=2
return o.d
default:if(n.c[d]===0)A.Hm()
return 0}}}
A.rE.prototype={
gl(a){return this.f+this.e-this.w},
da(a){var s,r,q,p=this,o=p.e
if(o+a<=p.d)return
s=p.w
if(s>0&&o-s>=p.a){r=p.c
B.d.N(r,0,o-s,r,s)
s=p.e
r=p.w
s=p.e=s-r
o=p.y
p.y=o>r?o-r:0
o=p.w=0
q=s
s=o
o=q}if(s===0&&a===p.x&&o>=p.a+a){p.eF(p.b,p.y,o)
o=p.f
s=p.e
p.f=o+s
p.r=s
p.y=p.e=0
return}p.nF(a,!0)},
eF(a,b,c){var s,r,q
for(s=b;s<c;s=q){r=c-s
r=r<1048576?r:1048576
q=s+r
a.bI(this.c,s,q)}},
nF(a,b){var s,r,q=this,p=q.e,o=p+a,n=q.d
if(n===0)n=o
s=b?q.w+q.a+2*a:0
while(n<o){n=n<<1>>>0
if(b&&n>=33554432){n=s
break}}if(b&&n>s)n=s
if(n<o)n=o
r=new Uint8Array(n+32)
B.d.a7(r,0,p,q.c)
q.c=r
q.d=n},
sU(a){this.e=A.q(a)}}
A.rt.prototype={
fg(a,b,c){return A.mw(b,null,new A.rv(this,!1,!0,a))},
nw(a9,b0,b1){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8=null
for(p=b0 instanceof A.hr,o=this.a,n=this.b,m=0,l=0;!a9.gan();){if(a9.gl(a9)<4)throw A.e(A.bA("Trailing bytes are not a frame"))
k=A.A6(a9.aM(4,a9.gU()).X(),0)
if(k>=407710288&&k<=407710303){if(a9.gl(a9)<8)throw A.e(A.bA("Skippable frame header is truncated"))
j=8+A.A6(a9.aM(8,a9.gU()).X(),4)
if(a9.gl(a9)<j)throw A.e(A.bA("Skippable frame is truncated"))
a9.a9(0,j);++l
continue}if(k!==4247762216)throw A.e(A.bA("Not a zstd frame"))
i=a9.gl(a9)<18?a9.gl(a9):18
s=A.Jn(a9.aM(i,a9.gU()).X(),4,i,o)
r=n
if(s.d!==0)j=r==null||r.a!==s.d
else j=!1
if(j)throw A.e(A.bA("Frame needs dictionary "+s.d))
a9.a9(0,4+s.a)
j=s.b
h=new A.rE(j,b0,new Uint8Array(0))
h.z=p
q=h
if(r!=null&&!B.d.gW(r.b)){j=q
g=r.b
f=g.length
j.da(f)
B.d.a7(j.c,0,f,g)
j.w=j.e=f}if(a8==null)a8=new Uint8Array(131075)
j=a8.length
g=s.b
if(j<(g<131072?g:131072)+3){j=s.b
j=j<131072?j:131072
a8=new Uint8Array(j+3)}try{j=new Uint8Array(0)
g=new Uint16Array(2048)
f=A.EX()
e=new Uint32Array(4)
d=new Uint32Array(4)
c=new Uint16Array(1440)
b=new Uint8Array(1440)
a=new Uint8Array(1440)
a0=new Uint32Array(1440)
a1=new DataView(new ArrayBuffer(0))
a2=new Int32Array(3)
a3=new Int32Array(3)
a4=new Int32Array(3)
a5=new Int16Array(53)
a6=new Uint8Array(512)
c=new A.lk(c,b,a,a0,a1,a2,a3,a4,a5,a6,new Uint16Array(53))
b=c.go3()
b.$5(1280,0,$.D_(),35,6)
b.$5(1376,2,$.D0(),52,6)
b.$5(1344,1,$.D1(),28,5)
b=new Uint32Array(3)
a=new A.re(0,0,new A.eJ(0,0),new A.eJ(0,0),new A.eJ(0,0),new A.eJ(0,0),new A.eJ(0,0),new Uint8Array(32))
a.b_()
new A.rw(new A.rs(new A.rC(j,new A.rB(g),f,e,d),c),b,a).on(a9,q,s,!1,r,a8)}finally{j=q
a7=j.b
g=j.e
f=j.w
if(g>f){e=j.y
j.eF(a7,e>f?e:f,g)
j.f=j.f+(j.e-j.w)
j.y=j.r=j.w=j.e=0}}++m}if(m===0&&l===0)throw A.e(A.bA("No frame: the input is empty"))}}
A.rv.prototype={
$1(a){var s=this,r=s.b
return A.fT("zstd",r,s.c,new A.ru(s.a,s.d,a,r))},
$S:18}
A.ru.prototype={
$0(){var s=this
s.a.nw(s.b,s.c,s.d)
return!0},
$S:12}
A.hr.prototype={
dv(a){var s=this.c
if((this.d+=a)>s){this.e=!0
throw A.e(A.mJ("The decoded data is larger than the "+s+" bytes allowed"))}},
gl(a){var s=this.b
return s.gl(s)},
bC(){return this.b.bC()},
bH(a){this.dv(1)
this.b.bH(a)},
bp(a,b){t.L.a(a)
this.dv(a.length)
this.b.bp(a,b)},
av(a){return this.bp(a,null)},
eh(a){this.dv(a.gl(a))
this.b.eh(a)},
dl(a,b){this.dv(b)
this.b.dl(a,b)},
b3(a,b){return this.b.b3(a,b)},
bX(a){return this.b3(a,null)}}
A.eJ.prototype={
fb(a,b,c){var s,r,q=this,p=q.b+c
q.b=p>>>0
s=q.a
r=p>=4294967296?1:0
q.a=s+b+r>>>0}}
A.re.prototype={
b_(){var s,r=this,q=3266489917,p=r.c,o=p.a=r.a,n=p.b=r.b
p.fb(0,2654435761,2246822535)
p.fb(0,q,668265295)
p=r.d
p.a=o
p.b=n
p.fb(0,q,668265295)
p=r.e
p.a=o
p.b=n
p=r.f
p.a=o
p.b=n
s=n-2246822535
p.b=s>>>0
n=s<0?1:0
p.a=o-2654435761-n>>>0
r.x=r.w=0}}
A.x2.prototype={
$1(a){var s,r="\xc7\xfc\xe9\xe2\xe4\xe0\xe5\xe7\xea\xeb\xe8\xef\xee\xec\xc4\xc5\xc9\xe6\xc6\xf4\xf6\xf2\xfb\xf9\xff\xd6\xdc\xa2\xa3\xa5\u20a7\u0192\xe1\xed\xf3\xfa\xf1\xd1\xaa\xba\xbf\u2310\xac\xbd\xbc\xa1\xab\xbb\u2591\u2592\u2593\u2502\u2524\u2561\u2562\u2556\u2555\u2563\u2551\u2557\u255d\u255c\u255b\u2510\u2514\u2534\u252c\u251c\u2500\u253c\u255e\u255f\u255a\u2554\u2569\u2566\u2560\u2550\u256c\u2567\u2568\u2564\u2565\u2559\u2558\u2552\u2553\u256b\u256a\u2518\u250c\u2588\u2584\u258c\u2590\u2580\u03b1\xdf\u0393\u03c0\u03a3\u03c3\xb5\u03c4\u03a6\u0398\u03a9\u03b4\u221e\u03c6\u03b5\u2229\u2261\xb1\u2265\u2264\u2320\u2321\xf7\u2248\xb0\u2219\xb7\u221a\u207f\xb2\u25a0\xa0"
A.q(a)
if(a<128)s=a
else{s=a-128
if(!(s<128))return A.a(r,s)
s=r.charCodeAt(s)}return s},
$S:2}
A.mF.prototype={}
A.mG.prototype={
py(a,b,c){var s,r,q,p,o,n,m,l=this,k=l.e,j=a.length,i=b
for(;;){if(!(i<c&&l.f<32))break
s=i+1
if(!(i<j))return A.a(a,i)
r=a[i]
q=l.f++
if(!(q>=0&&q<32))return A.a(k,q)
q=k[q]
a.$flags&2&&A.f(a)
a[i]=(r^q)>>>0
i=s}while(i<c){l.mE()
p=c-i
p=p<32?p:32
for(r=a.$flags|0,o=0;o<p;++o){q=i+o
if(!(q>=0&&q<j))return A.a(a,q)
n=a[q]
m=k[o]
r&2&&A.f(a)
a[q]=(n^m)>>>0}i+=p
l.f=p}},
mE(){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1=this,a2=a1.d,a3=a1.a,a4=a2[0],a5=a2[1],a6=a2[2],a7=a2[3],a8=a2[4],a9=a2[5],b0=a2[6],b1=a2[7],b2=a2[8],b3=a2[9],b4=a2[10],b5=a2[11],b6=a2[12],b7=a2[13],b8=a2[14],b9=a2[15]
a1.hM()
s=a2[0]
r=a2[1]
q=a2[2]
p=a2[3]
o=a3.length
if(0>=o)return A.a(a3,0)
n=((s<<24|r<<16|q<<8|p)^a3[0])>>>0
p=a2[4]
q=a2[5]
r=a2[6]
s=a2[7]
if(1>=o)return A.a(a3,1)
m=((p<<24|q<<16|r<<8|s)^a3[1])>>>0
s=a2[8]
r=a2[9]
q=a2[10]
p=a2[11]
if(2>=o)return A.a(a3,2)
l=((s<<24|r<<16|q<<8|p)^a3[2])>>>0
p=a2[12]
q=a2[13]
r=a2[14]
s=a2[15]
if(3>=o)return A.a(a3,3)
k=((p<<24|q<<16|r<<8|s)^a3[3])>>>0
a1.hM()
j=((a4<<24|a5<<16|a6<<8|a7)^a3[0])>>>0
i=((a8<<24|a9<<16|b0<<8|b1)^a3[1])>>>0
h=((b2<<24|b3<<16|b4<<8|b5)^a3[2])>>>0
g=((b6<<24|b7<<16|b8<<8|b9)^a3[3])>>>0
for(a4=a1.b,f=4,e=1;e<a4;++e,f+=4,k=a0,l=a,m=b,n=c,g=a6,h=a5,i=b3,j=d){a5=j>>>24
if(!(a5<256))return A.a(B.o,a5)
a5=B.o[a5]
a6=B.D[i>>>16&255]
a7=B.E[h>>>8&255]
a8=B.F[g&255]
if(!(f<o))return A.a(a3,f)
a9=a3[f]
d=(a5^a6^a7^a8^a9)>>>0
a8=i>>>24
if(!(a8<256))return A.a(B.o,a8)
a8=B.o[a8]
a7=B.D[h>>>16&255]
a6=B.E[g>>>8&255]
a5=B.F[j&255]
b0=f+1
if(!(b0<o))return A.a(a3,b0)
b0=a3[b0]
b3=(a8^a7^a6^a5^b0)>>>0
a5=h>>>24
if(!(a5<256))return A.a(B.o,a5)
a5=B.o[a5]
a6=B.D[g>>>16&255]
a7=B.E[j>>>8&255]
a8=B.F[i&255]
b1=f+2
if(!(b1<o))return A.a(a3,b1)
b1=a3[b1]
a5=(a5^a6^a7^a8^b1)>>>0
a8=g>>>24
if(!(a8<256))return A.a(B.o,a8)
a8=B.o[a8]
a7=B.D[j>>>16&255]
a6=B.E[i>>>8&255]
b2=B.F[h&255]
b4=f+3
if(!(b4<o))return A.a(a3,b4)
b4=a3[b4]
a6=(a8^a7^a6^b2^b4)>>>0
b2=n>>>24
if(!(b2<256))return A.a(B.o,b2)
c=(B.o[b2]^B.D[m>>>16&255]^B.E[l>>>8&255]^B.F[k&255]^a9)>>>0
a9=m>>>24
if(!(a9<256))return A.a(B.o,a9)
b=(B.o[a9]^B.D[l>>>16&255]^B.E[k>>>8&255]^B.F[n&255]^b0)>>>0
b0=l>>>24
if(!(b0<256))return A.a(B.o,b0)
a=(B.o[b0]^B.D[k>>>16&255]^B.E[n>>>8&255]^B.F[m&255]^b1)>>>0
b1=k>>>24
if(!(b1<256))return A.a(B.o,b1)
a0=(B.o[b1]^B.D[n>>>16&255]^B.E[m>>>8&255]^B.F[l&255]^b4)>>>0}if(!(f<o))return A.a(a3,f)
a1.bP(j,i,h,g,a3[f],0)
a4=f+1
if(!(a4<o))return A.a(a3,a4)
a1.bP(i,h,g,j,a3[a4],4)
a5=f+2
if(!(a5<o))return A.a(a3,a5)
a1.bP(h,g,j,i,a3[a5],8)
a6=f+3
if(!(a6<o))return A.a(a3,a6)
a1.bP(g,j,i,h,a3[a6],12)
a1.bP(n,m,l,k,a3[f],16)
a1.bP(m,l,k,n,a3[a4],20)
a1.bP(l,k,n,m,a3[a5],24)
a1.bP(k,n,m,l,a3[a6],28)},
hM(){var s,r,q,p=this.d
for(s=p.$flags|0,r=0;r<16;++r){q=p[r]
s&2&&A.f(p)
if(!(r<16))return A.a(p,r)
p[r]=q+1
if(p[r]!==0)break}},
bP(a,b,c,d,e,f){var s,r,q=a>>>24
if(!(q<256))return A.a(B.r,q)
s=(B.r[q]<<24|B.r[b>>>16&255]<<16|B.r[c>>>8&255]<<8|B.r[d&255])^e
q=this.e
q.$flags&2&&A.f(q)
if(!(f<32))return A.a(q,f)
q[f]=s>>>24
r=f+1
if(!(r<32))return A.a(q,r)
q[r]=s>>>16&255
r=f+2
if(!(r<32))return A.a(q,r)
q[r]=s>>>8&255
r=f+3
if(!(r<32))return A.a(q,r)
q[r]=s&255}}
A.cW.prototype={}
A.dy.prototype={}
A.h1.prototype={}
A.eW.prototype={}
A.h2.prototype={}
A.eX.prototype={}
A.h6.prototype={
b4(){return"ByteOrder."+this.b}}
A.pf.prototype={
gl(a){return this.c},
bI(a,b,c){return this.dA(A.aj(a,b,c))},
bp(a,b){var s
t.L.a(a)
s=A.aj(a,0,a.length)
this.dA(s)},
av(a){return this.bp(a,null)},
bH(a){var s,r,q,p=this
if(p.r!=null)p.dA(new Uint8Array(A.ak(A.d([a],t.t))))
else{++p.c
s=p.e
r=p.f
q=r+1
p.f=q
s.$flags&2&&A.f(s)
if(!(r>=0&&r<65536))return A.a(s,r)
s[r]=a
if(q===65536)p.dz()}},
eh(a){var s,r,q=a.gU(),p=new Uint8Array(65536)
try{while(!a.gan()){s=a.ea(p,0,J.L(p))
r=s
if(typeof r!=="number")return r.cH()
if(r<=0)break
this.dA(A.aj(p,0,s))}}finally{a.aL(q)}},
dA(a){var s,r,q,p,o,n,m=this,l=a.length
if(l===0)return
m.c+=l
s=m.r
if(s!=null)s.$1(a)
if(l>=65536){m.dz()
for(s=m.b,r=0;r<l;r=q){q=r+65536
s.j(0,new Uint8Array(A.ak(A.aj(a,r,q<l?q:l))))}return}for(s=m.e,r=0;r<l;){p=m.f
o=65536-p
n=l-r
if(o>n)o=n
B.d.N(s,p,p+o,a,r)
r+=o
if((m.f+=o)===65536)m.dz()}},
dz(){var s=this,r=s.f
if(r===0)return
s.b.j(0,new Uint8Array(A.ak(A.aj(s.e,0,r))))
s.f=0},
b3(a,b){return A.l(A.aF("a streamed result cannot be read back"))},
bX(a){return this.b3(a,null)},
bC(){return this.dz()}}
A.t0.prototype={}
A.n0.prototype={}
A.hf.prototype={}
A.jG.prototype={
gl(a){var s=this.a.length
return s},
dq(){return A.bq(this.a,B.f,null,null)}}
A.nF.prototype={}
A.bD.prototype={
ci(a,b,c,d){var s,r,q,p
if(d==null)d=0
A.aU(d,"offset")
if(d<0)d=0
else{s=a.length
if(d>s)d=s}r=a.length-d
if(c==null)c=r
if(c<0||c>r)c=r
q=t.p.b(a)?a:new Uint8Array(A.ak(a))
p=J.cU(B.d.gA(q),q.byteOffset+d,c)
this.b=p
this.d=p.length},
gU(){return this.c},
gl(a){var s=this.b
return s==null?0:s.length-this.c},
gan(){var s=this.c,r=this.d
r===$&&A.k()
return s>=r},
aL(a){this.c=a},
b_(){this.c=0},
jD(a){var s,r=this,q=r.c
if(a>=q)r.c=0
else{s=r.d
s===$&&A.k()
if(a<=q-s)r.c=s
else r.c=q-a}},
pH(){return this.jD(1)},
a9(a,b){var s,r=this,q=r.d
q===$&&A.k()
s=r.c
if(b>=q-s)r.c=q
else if(b<=-s)r.c=0
else r.c=s+b},
en(a,b,c){var s,r=this,q=r.b
if(q==null)return A.bq(A.d([],t.t),B.f,null,null)
if(c==null)c=r.c
if(b==null){s=r.d
s===$&&A.k()
b=s-c}return A.bq(q,r.a,b,c)},
aM(a,b){return this.en(null,a,b)},
kh(a){return this.en(null,null,a)},
P(){var s,r=this.b
r.toString
s=this.c++
if(!(s>=0&&s<r.length))return A.a(r,s)
return r[s]},
jQ(a){var s,r,q=this,p=q.b
if(p==null||a>p.length-q.c)return null
s=q.c
r=A.aj(p,s,s+a)
q.c+=a
return r},
ea(a,b,c){var s,r,q,p=this.b
if(p==null)return 0
s=p.length
r=this.c
q=s-r
q=c>q?q:c
if(q<=0)return 0
B.d.N(a,b,b+q,p,r)
this.c+=q
return q},
X(){var s,r,q,p,o=this,n=o.b
if(n==null)return new Uint8Array(0)
s=o.gl(0)
r=n.length
q=o.c
p=r-q
if(s<0||s>p)s=p
if(q<0)throw A.e(A.aH(q,0,r,"position",null))
return J.cU(B.d.gA(n),o.b.byteOffset+o.c,s)}}
A.jN.prototype={
jQ(a){return null},
ft(a){return this.aM(a,this.gU())},
a0(){var s=this.P(),r=this.P()
if(this.a===B.M)return(s<<8|r)>>>0
return(r<<8|s)>>>0},
V(){var s=this,r=s.P(),q=s.P(),p=s.P(),o=s.P()
if(s.a===B.M)return(r<<24|q<<16|p<<8|o)>>>0
return(o<<24|p<<16|q<<8|r)>>>0},
aZ(){var s=this,r=s.P(),q=s.P(),p=s.P(),o=s.P(),n=s.P(),m=s.P(),l=s.P(),k=s.P()
if(s.a===B.M)return(B.c.ai(r,56)|B.c.ai(q,48)|B.c.ai(p,40)|B.c.ai(o,32)|n<<24|m<<16|l<<8|k)>>>0
return(B.c.ai(k,56)|B.c.ai(l,48)|B.c.ai(m,40)|B.c.ai(n,32)|o<<24|p<<16|q<<8|r)>>>0},
ac(a){var s=this,r=s.aM(a,s.gU())
s.aL(s.gU()+r.gl(r))
return r},
jA(a,b){return new A.nG(b).$1(this.ac(a).X())},
fw(a){return this.jA(a,!0)},
sdY(a){this.a=t.EY.a(a)}}
A.nG.prototype={
$1(a){var s,r,q
t.L.a(a)
try{s=this.a?B.bq.M(a):A.bv(a,0,null)
return s}catch(r){q=A.bv(a,0,null)
return q}},
$S:187}
A.db.prototype={
bC(){},
b1(){return J.cU(B.d.gA(this.c),this.c.byteOffset,this.b)},
bH(a){var s,r,q=this
if(q.b===q.c.length)q.lL()
s=q.c
r=q.b++
s.$flags&2&&A.f(s)
if(!(r>=0&&r<s.length))return A.a(s,r)
s[r]=a},
bp(a,b){var s,r,q,p,o=this
t.L.a(a)
if(b==null)b=a.length
while(s=o.b,r=s+b,q=o.c,p=q.length,r>p)o.dE(r-p)
B.d.a7(q,s,r,a)
o.b+=b},
av(a){return this.bp(a,null)},
eh(a){var s,r,q,p,o,n=this
if(a instanceof A.bD){s=a.gl(0)
while(r=n.b,q=r+s,p=n.c,o=p.length,q>o)n.dE(q-o)
o=a.b
if(o!=null)B.d.N(p,r,q,o,a.c)
n.b+=s
return}if(a instanceof A.nF){n.av(a.X())
return}r=n.b+a.gl(a)
q=n.c
if(r>q.length){r=new Uint8Array(r)
B.d.a7(r,0,n.b,q)
n.c=r}A.Il(a,n)},
dl(a,b){var s,r,q,p,o,n,m,l,k,j,i=this
while(s=i.b,r=s+b,q=i.c,p=q.length,r>p)i.dE(r-p)
o=s-a
if(a>=b)B.d.N(q,s,r,q,o)
else for(n=q.$flags|0,m=o;s<r;s=l,m=k){l=s+1
k=m+1
if(!(m>=0&&m<p))return A.a(q,m)
j=q[m]
n&2&&A.f(q)
if(!(s>=0))return A.a(q,s)
q[s]=j}i.b+=b},
b3(a,b){var s=this
if(a<0)a=s.b+a
if(b==null)b=s.b
else if(b<0)b=s.b+b
return J.cU(B.d.gA(s.c),s.c.byteOffset+a,b-a)},
bX(a){return this.b3(a,null)},
dE(a){var s,r=this.c,q=r.length,p=q+(a==null?1:a),o=q===0?32768:q*2
if(o<p)o=p
s=new Uint8Array(o)
B.d.a7(s,0,this.b,r)
this.c=s},
lL(){return this.dE(null)},
gl(a){return this.b}}
A.cM.prototype={
bI(a,b,c){this.av(A.aj(a,b,c))},
dl(a,b){var s,r=this
for(s=-a;b>a;){r.av(r.bX(s))
b-=a}if(b===a)r.av(r.bX(s))
else r.av(r.b3(s,b-a))},
b1(){return this.b3(0,this.gl(this))}}
A.pd.prototype={
b_(){B.n.a6(this.a,0,B.ea)
this.e=this.d=0},
bV(a,b,c){var s,r,q,p,o,n,m=this
if(c<=0)return
m.e+=c
s=b+c
r=m.d
if(r>0){q=64-r
if(c<q)q=c
p=m.c
B.d.N(p,r,r+q,a,b)
o=b+q
if((m.d+=q)<64)return
m.dQ(p,0,64)
m.d=0}else o=b
n=o+((s-o&4294967232)>>>0)
m.dQ(a,o,n)
r=s-n
B.d.N(m.c,0,r,a,n)
m.d=r},
cA(a,b){var s,r,q,p,o,n,m,l,k=this,j=k.c,i=k.d,h=i+1
j.$flags&2&&A.f(j)
if(!(i>=0&&i<64))return A.a(j,i)
j[i]=128
if(h>56){B.d.R(j,h,64,0)
k.dQ(j,0,64)
i=0}else i=h
B.d.R(j,i,56,0)
s=k.e*8
for(r=j.$flags|0,q=63;q>=56;--q){p=B.c.B(s,256)
r&2&&A.f(j)
if(!(q<64))return A.a(j,q)
j[q]=p
s=B.c.I(s,256)}k.dQ(j,0,64)
for(r=k.a,p=a.$flags|0,q=0;q<5;++q){o=r[q]
n=b+4*q
p&2&&A.f(a)
m=a.length
if(!(n<m))return A.a(a,n)
a[n]=o>>>24
l=n+1
if(!(l<m))return A.a(a,l)
a[l]=o>>>16&255
l=n+2
if(!(l<m))return A.a(a,l)
a[l]=o>>>8&255
n+=3
if(!(n<m))return A.a(a,n)
a[n]=o&255}k.b_()},
f3(a){B.n.a6(this.a,0,a)
this.d=0
this.e=64},
dQ(a,b,c){var s,r,q,p,o,n,m,l,k=this.b
for(s=a.length;b<c;b+=64){for(r=k.$flags|0,q=0;q<16;++q){p=b+4*q
if(!(p>=0&&p<s))return A.a(a,p)
o=a[p]
n=p+1
if(!(n<s))return A.a(a,n)
n=a[n]
m=p+2
if(!(m<s))return A.a(a,m)
m=a[m]
l=p+3
if(!(l<s))return A.a(a,l)
l=a[l]
r&2&&A.f(k)
if(!(q<80))return A.a(k,q)
k[q]=(o<<24|n<<16|m<<8|l)>>>0}this.ho()}},
ho(){var s,r,q,p,o,n,m,l,k,j=this.a,i=this.b
for(s=i.$flags|0,r=16;r<80;++r){q=i[r-3]^i[r-8]^i[r-14]^i[r-16]
s&2&&A.f(i)
if(!(r<80))return A.a(i,r)
i[r]=(q<<1|q>>>31)>>>0}p=j[0]
o=j[1]
n=j[2]
m=j[3]
l=j[4]
for(k=p,r=0;r<20;r+=5){l=l+1518500249+i[r]+((m^o&(n^m))>>>0)+((k<<5|k>>>27)>>>0)>>>0
o=(o<<30|o>>>2)>>>0
m=m+1518500249+i[r+1]+((n^k&(o^n))>>>0)+((l<<5|l>>>27)>>>0)>>>0
k=(k<<30|k>>>2)>>>0
n=n+1518500249+i[r+2]+((o^l&(k^o))>>>0)+((m<<5|m>>>27)>>>0)>>>0
l=(l<<30|l>>>2)>>>0
o=o+1518500249+i[r+3]+((k^m&(l^k))>>>0)+((n<<5|n>>>27)>>>0)>>>0
m=(m<<30|m>>>2)>>>0
k=k+1518500249+i[r+4]+((l^n&(m^l))>>>0)+((o<<5|o>>>27)>>>0)>>>0
n=(n<<30|n>>>2)>>>0}for(r=20;r<40;r+=5){l=l+1859775393+i[r]+((o^n^m)>>>0)+((k<<5|k>>>27)>>>0)>>>0
o=(o<<30|o>>>2)>>>0
m=m+1859775393+i[r+1]+((k^o^n)>>>0)+((l<<5|l>>>27)>>>0)>>>0
k=(k<<30|k>>>2)>>>0
n=n+1859775393+i[r+2]+((l^k^o)>>>0)+((m<<5|m>>>27)>>>0)>>>0
l=(l<<30|l>>>2)>>>0
o=o+1859775393+i[r+3]+((m^l^k)>>>0)+((n<<5|n>>>27)>>>0)>>>0
m=(m<<30|m>>>2)>>>0
k=k+1859775393+i[r+4]+((n^m^l)>>>0)+((o<<5|o>>>27)>>>0)>>>0
n=(n<<30|n>>>2)>>>0}for(r=40;r<60;r+=5){l=l+2400959708+i[r]+((o&n|m&(o|n))>>>0)+((k<<5|k>>>27)>>>0)>>>0
o=(o<<30|o>>>2)>>>0
m=m+2400959708+i[r+1]+((k&o|n&(k|o))>>>0)+((l<<5|l>>>27)>>>0)>>>0
k=(k<<30|k>>>2)>>>0
n=n+2400959708+i[r+2]+((l&k|o&(l|k))>>>0)+((m<<5|m>>>27)>>>0)>>>0
l=(l<<30|l>>>2)>>>0
o=o+2400959708+i[r+3]+((m&l|k&(m|l))>>>0)+((n<<5|n>>>27)>>>0)>>>0
m=(m<<30|m>>>2)>>>0
k=k+2400959708+i[r+4]+((n&m|l&(n|m))>>>0)+((o<<5|o>>>27)>>>0)>>>0
n=(n<<30|n>>>2)>>>0}for(r=60;r<80;r+=5){l=l+3395469782+i[r]+((o^n^m)>>>0)+((k<<5|k>>>27)>>>0)>>>0
o=(o<<30|o>>>2)>>>0
s=r+1
if(!(s<80))return A.a(i,s)
m=m+3395469782+i[s]+((k^o^n)>>>0)+((l<<5|l>>>27)>>>0)>>>0
k=(k<<30|k>>>2)>>>0
s=r+2
if(!(s<80))return A.a(i,s)
n=n+3395469782+i[s]+((l^k^o)>>>0)+((m<<5|m>>>27)>>>0)>>>0
l=(l<<30|l>>>2)>>>0
s=r+3
if(!(s<80))return A.a(i,s)
o=o+3395469782+i[s]+((m^l^k)>>>0)+((n<<5|n>>>27)>>>0)>>>0
m=(m<<30|m>>>2)>>>0
s=r+4
if(!(s<80))return A.a(i,s)
k=k+3395469782+i[s]+((n^m^l)>>>0)+((o<<5|o>>>27)>>>0)>>>0
n=(n<<30|n>>>2)>>>0}j.$flags&2&&A.f(j)
if(0>=5)return A.a(j,0)
j[0]=p+k
s=j[1]
if(1>=5)return A.a(j,1)
j[1]=s+o
s=j[2]
if(2>=5)return A.a(j,2)
j[2]=s+n
s=j[3]
if(3>=5)return A.a(j,3)
j[3]=s+m
s=j[4]
if(4>=5)return A.a(j,4)
j[4]=s+l}}
A.nB.prototype={
kz(a){var s,r,q,p,o=this,n=new Uint8Array(64),m=a.length
if(m>64){s=o.a
s.bV(a,0,m)
s.cA(n,0)}else B.d.a7(n,0,m,a)
for(r=0;r<64;++r){m=n[r]
if(!(r<64))return A.a(n,r)
n[r]=m^54}m=o.a
m.bV(n,0,64)
s=o.b
q=m.a
B.n.a6(s,0,q)
for(r=0;r<64;++r){p=n[r]
if(!(r<64))return A.a(n,r)
n[r]=p^106}m.b_()
m.bV(n,0,64)
B.n.a6(o.c,0,q)
m.f3(s)},
cA(a,b){var s=this,r=s.a,q=s.d
r.cA(q,0)
r.f3(s.c)
r.bV(q,0,20)
r.cA(a,b)
r.f3(s.b)}}
A.jz.prototype={}
A.k6.prototype={
j_(a,b){var s,r,q,p=this.$ti.h("h<1>?")
p.a(a)
p.a(b)
if(a===b)return!0
p=J.X(a)
s=p.gl(a)
r=J.X(b)
if(s!==r.gl(b))return!1
for(q=0;q<s;++q)if(!J.H(p.i(a,q),r.i(b,q)))return!1
return!0},
j5(a){var s,r,q
this.$ti.h("h<1>?").a(a)
for(s=J.X(a),r=0,q=0;q<s.gl(a);++q){r=r+J.bB(s.i(a,q))&2147483647
r=r+(r<<10>>>0)&2147483647
r^=r>>>6}r=r+(r<<3>>>0)&2147483647
r^=r>>>11
return r+(r<<15>>>0)&2147483647}}
A.fx.prototype={
c7(a,b){var s=this.a
return new A.bR(s,A.J(s).h("@<1>").t(b).h("bR<1,2>"))},
q(a,b){return B.a.q(this.a,b)},
a4(a,b){var s=this.a
if(!(b>=0&&b<s.length))return A.a(s,b)
return s[b]},
bk(a,b){return B.a.bk(this.a,this.$ti.h("r(1)").a(b))},
gE(a){return B.a.gE(this.a)},
ap(a,b,c,d){return B.a.ap(this.a,d.a(b),this.$ti.t(d).h("1(1,2)").a(c),d)},
gW(a){return this.a.length===0},
gad(a){return this.a.length!==0},
gu(a){var s=this.a
return new J.b0(s,s.length,A.J(s).h("b0<1>"))},
T(a,b){return B.a.T(this.a,b)},
gD(a){return B.a.gD(this.a)},
gl(a){return this.a.length},
aX(a,b,c){var s=this.a,r=A.J(s)
return new A.ai(s,r.t(c).h("1(2)").a(this.$ti.t(c).h("1(2)").a(b)),r.h("@<1>").t(c).h("ai<1,2>"))},
a9(a,b){var s=this.a
return A.aK(s,b,null,A.J(s).c)},
aJ(a,b){var s=this.a
return A.aK(s,0,A.bQ(b,"count",t.S),A.J(s).c)},
cb(a){var s=this.a
return A.zq(s,A.J(s).c)},
ee(a,b){var s=this.a,r=A.J(s)
return new A.a6(s,r.h("r(1)").a(this.$ti.h("r(1)").a(b)),r.h("a6<1>"))},
p(a){return A.nI(this.a,"[","]")},
$ii:1}
A.h9.prototype={
i(a,b){var s=this.a
if(!(b>=0&&b<s.length))return A.a(s,b)
return s[b]},
m(a,b,c){B.a.m(this.a,b,this.$ti.c.a(c))},
j(a,b){B.a.j(this.a,this.$ti.c.a(b))},
c7(a,b){var s=this.a
return new A.bR(s,A.J(s).h("@<1>").t(b).h("bR<1,2>"))},
sD(a,b){var s,r=this
r.$ti.c.a(b)
s=r.a.length
if(s===0)throw A.e(A.zg(0,r,null,null,null))
r.m(0,s-1,b)},
ca(a){var s=this.a
if(0>=s.length)return A.a(s,-1)
return s.pop()},
gec(a){var s=this.a
return new A.bY(s,A.J(s).h("bY<1>"))},
ah(a,b){B.a.ah(this.a,this.$ti.h("b(1,1)?").a(b))},
a8(a,b,c){return B.a.a8(this.a,b,c)},
$iI:1,
$ih:1}
A.v5.prototype={
$1(a){return t.ji.a(a).c.$0().a===this.a},
$S:74}
A.h0.prototype={
b4(){return"Addition."+this.b}}
A.fb.prototype={
aI(a,b,c){return this.pL(a,b,t.mP.a(c))},
pL(b7,b8,b9){var s=0,r=A.a5(t.X),q,p=2,o=[],n=[],m=this,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6
var $async$aI=A.a0(function(c0,c1){if(c0===1){o.push(c1)
s=p}for(;;)switch(s){case 0:b0=new A.nV(b8)
b1=new A.nU(b8)
b2=new A.nP(b8)
b3=new A.nW(b8)
case 3:switch(b7){case"pack":s=5
break
case"model":s=6
break
case"link":s=7
break
case"add":s=8
break
case"divide":s=9
break
case"analyse":s=10
break
case"assemble":s=11
break
case"translate":s=12
break
case"encode":s=13
break
default:s=14
break}break
case 5:s=15
return A.C(A.DQ(b0.$1(0),new A.nQ(b9)),$async$aI)
case 15:g=c1
q=A.d([A.my(g.a),B.k.d3(g.b,null)],t.tl)
s=1
break
case 6:s=16
return A.C(m.cQ(b0.$1(0),A.xs(b9)),$async$aI)
case 16:q=c1
s=1
break
case 7:i=b2.$1(0)
f=b2.$1(1)
e=A.d([],t.lD)
for(d=J.X(b8),c=2;c<d.gl(b8);c+=2)e.push(new A.m(b2.$1(c),b2.$1(c+1)))
b=A.EJ(i,f,e)
s=17
return A.C(A.jR(b.bU(),A.xs(b9)),$async$aI)
case 17:i=b.e
i===$&&A.k()
q=A.my(i)
s=1
break
case 8:i=B.a.i(B.dv,b1.$1(0))
f=b2.$1(1)
e=A.d([],t.k)
for(d=J.X(b8),c=2;c<d.gl(b8);++c)e.push(b2.$1(c))
q=A.my(A.I2(new A.iK(i,e,f)))
s=1
break
case 9:i=A.cw(b2.$1(0))
a=B.m.iL(i.b/3000)
a0=b1.$1(1)
f=a0<a?a0:a
a1=new A.hW(i,"").pv(f)
f=t.zp
i=A.d([],f)
for(e=a1.length,a2=0;a2<a1.length;a1.length===e||(0,A.o)(a1),++a2){d=a1[a2]
B.a.F(i,A.d([d.a,d.b],f))}q=i
s=1
break
case 10:i={}
i.a=null
b4=new A.hW(A.cw(b2.$1(0)),"")
s=18
return A.C(m.cr(b0.$1(1)),$async$aI)
case 18:a3=b4.aI(c1,b1.$1(2),b1.$1(3))
f=a3.$ti
s=19
return A.C(A.jR(A.bV(a3,f.h("u(i.E)").a(new A.nR(i)),f.h("i.E"),t.i),A.xs(b9)),$async$aI)
case 19:q=B.k.d3(i.a,null)
s=1
break
case 11:i=b2.$1(0)
f=b0.$1(1)
i=A.cw(i)
e=A.d([],t.Fs)
for(d=b3.$1(2),a4=d.length,a5=t.G,a6=t.N,a7=t.a,a2=0;a2<d.length;d.length===a4||(0,A.o)(d),++a2)e.push(a5.a(B.k.ak(d[a2],null)).jm(0,new A.nS(),a6,a7))
q=A.my(new A.hW(i,f).o1(e))
s=1
break
case 12:f=m.b
e=b0.$1(0)
a8=f.i(0,e)
s=a8==null?20:21
break
case 20:b4=A
b5=A
b6=A
s=22
return A.C(m.cr(b0.$1(0)),$async$aI)
case 22:a8=new b4.jx(b5.DZ(b6.nh(c1),!0),2)
f.m(0,e,a8)
case 21:l=a8
a9=A.b6(J.al(b8,1))
k=a9==null?null:a9
f=new A.cj(A.bQ(t.fL.a(l).dj(b3.$1(2),k),"stream",t.K),t.i4)
p=23
e=t.fl,d=t.tl
case 26:s=28
return A.C(f.k(),$async$aI)
case 28:if(!c1){s=27
break}j=f.gn()
i=A.d([j.b],d)
for(a4=J.x(j.a);a4.k();){h=a4.gn()
J.by(i,A.d([h.a,h.b],e))}b9.$1(B.k.d3(i,null))
s=26
break
case 27:n.push(25)
s=24
break
case 23:n=[2]
case 24:p=2
s=29
return A.C(f.b8(),$async$aI)
case 29:s=n.pop()
break
case 25:q=null
s=1
break
case 13:i=m.b
f=b0.$1(0)
l=i.i(0,f)
s=l==null?30:31
break
case 30:b4=A
b5=A
b6=A
s=32
return A.C(m.cr(b0.$1(0)),$async$aI)
case 32:l=new b4.jw(b5.E1(b6.nh(c1)))
i.m(0,f,l)
case 31:s=33
return A.C(t.DA.a(l).bj(b3.$1(1)).a_(0,new A.nT(b9)),$async$aI)
case 33:q=null
s=1
break
case 14:throw A.e(A.dz(b7,null,null))
case 4:case 1:return A.a3(q,r)
case 2:return A.a2(o.at(-1),r)}})
return A.a4($async$aI,r)},
cr(a){var s=0,r=A.a5(t.p),q,p=this,o
var $async$cr=A.a0(function(b,c){if(b===1)return A.a2(c,r)
for(;;)switch(s){case 0:s=3
return A.C(p.a.au("model-"+a+".gguf"),$async$cr)
case 3:o=c
q=o==null?A.l(A.kM("The model is not on this device")):o
s=1
break
case 1:return A.a3(q,r)}})
return A.a4($async$cr,r)},
cQ(a,b){return this.mC(a,t.mq.a(b))},
mC(a,b){var s=0,r=A.a5(t.X),q,p=2,o=[],n=[],m=this,l,k,j,i
var $async$cQ=A.a0(function(c,d){if(c===1){o.push(d)
s=p}for(;;)switch(s){case 0:A.yy()
i=A.d([],t.sL)
l=new A.eZ(i)
i=A.d([],t.k)
k=new A.lB(new A.ce(i))
p=3
j=B.a.e3(B.e9,new A.nM(a))
s=6
return A.C(A.bo(j,l,k,b),$async$cQ)
case 6:n.push(5)
s=4
break
case 3:n=[2]
case 4:p=2
l.aO()
s=n.pop()
break
case 5:s=7
return A.C(m.a.qd("model-"+a+".gguf",k.a.bt()),$async$cQ)
case 7:q=null
s=1
break
case 1:return A.a3(q,r)
case 2:return A.a2(o.at(-1),r)}})
return A.a4($async$cQ,r)}}
A.nV.prototype={
$1(a){return A.n(J.al(this.a,a))},
$S:32}
A.nU.prototype={
$1(a){return A.q(A.bm(J.al(this.a,a)))},
$S:2}
A.nP.prototype={
$1(a){return t.iT.a(J.al(this.a,a))},
$S:186}
A.nW.prototype={
$1(a){var s,r,q,p=A.d([],t.s)
for(s=J.dx(this.a,a),r=s.$ti,s=new A.Q(s,s.gl(0),r.h("Q<S.E>")),r=r.h("S.E");s.k();){q=s.d
p.push(A.n(q==null?r.a(q):q))}return p},
$S:171}
A.nQ.prototype={
$1(a){return this.a.$1(a)},
$S:41}
A.nR.prototype={
$1(a){t.sT.a(a)
this.a.a=a.b
return a.a},
$S:167}
A.nS.prototype={
$2(a,b){return new A.am(A.B(a),J.aq(t.j.a(b),t.N),t.yx)},
$S:154}
A.nT.prototype={
$1(a){return this.a.$1(t.B.a(a))},
$S:25}
A.nO.prototype={
$1(a){var s=this.a
if(a-s.a>=0.005){s.a=a
this.b.$1(a)}},
$S:34}
A.nN.prototype={
$1(a){t.ji.a(a)
return a.b&&a.c.$0().a===this.a},
$S:74}
A.nM.prototype={
$1(a){return t.hy.a(a).a===this.a},
$S:151}
A.lC.prototype={
be(a){var s=0,r=A.a5(t.Cj),q,p=this,o,n,m,l,k
var $async$be=A.a0(function(b,c){if(b===1)return A.a2(c,r)
for(;;)switch(s){case 0:n=A.EN()
m=a.b
l=B.a.gD(m.gjw())
s=3
return A.C(p.a.dP("GET",n.jC("sources/"+(l+(B.b.aD(m.gbn(),".zip")?"":".gz"))),null),$async$be)
case 3:k=c
n=k.b
o=k.w
if(n===200)o=B.b.aD(m.gbn(),".zip")?o:new A.jI().d0(o)
q=A.EC(A.zQ(o,t.L),n,null,B.B,!1,!0,null,null)
s=1
break
case 1:return A.a3(q,r)}})
return A.a4($async$be,r)},
aO(){return this.a.aO()}}
A.lB.prototype={
pl(a){t.xX.a(a)
return A.l(A.aF("Models are not converted in browsers"))},
cG(a){var s=0,r=A.a5(t.H),q,p=this
var $async$cG=A.a0(function(b,c){if(b===1)return A.a2(c,r)
for(;;)switch(s){case 0:q=p.a.j(0,new Uint8Array(A.ak(a)))
s=1
break
case 1:return A.a3(q,r)}})
return A.a4($async$cG,r)}}
A.wK.prototype={
$1(a){A.aa(a)
A.aa(A.aa(this.a.result).createObjectStore("files"))},
$S:36}
A.wL.prototype={
$1(a){A.y6(a)},
$S:143}
A.wM.prototype={
$1(a){},
$S:29}
A.uP.prototype={
$1(a){A.aa(a)
return this.a.cz(this.b.result)},
$S:26}
A.uQ.prototype={
$1(a){var s
A.aa(a)
s=A.u9(this.b.error)
s=s==null?null:A.n(s.message)
if(s==null)s="The browser refused to store data"
this.a.d_(new A.cy(s))},
$S:36}
A.ih.prototype={
au(a){var s=0,r=A.a5(t.Fx),q,p=this,o,n,m,l,k,j,i,h
var $async$au=A.a0(function(b,c){if(b===1)return A.a2(c,r)
for(;;)switch(s){case 0:j=new A.rZ(p)
s=3
return A.C(A.yd(A.aa(j.$0().get(a))),$async$au)
case 3:i=c
h=i==null
if(!(!h&&typeof i==="number")){t.id.a(i)
q=h?null:i
s=1
break}o=j.$0()
h=A.d([],t.rF)
for(i=A.q(A.bm(i)),n=a+"/",m=0;m<i;++m)h.push(A.yd(A.aa(o.get(n+m))))
s=4
return A.C(A.zd(h,t.X),$async$au)
case 4:l=c
k=new A.ce(A.d([],t.k))
for(h=J.x(l),n=t.iT;h.k();)k.j(0,n.a(h.gn()))
q=k.bt()
s=1
break
case 1:return A.a3(q,r)}})
return A.a4($async$au,r)},
qd(a,b){return this.lg(new A.t_(a,b))},
lg(a){var s,r,q
t.iC.a(a)
s=A.aa(this.a.transaction("files","readwrite"))
r=new A.U($.V,t.rK)
q=new A.cd(r,t.hb)
s.oncomplete=A.j4(new A.rX(q))
s.onabort=A.j4(new A.rY(q,s))
a.$1(A.aa(s.objectStore("files")))
return r},
$ipB:1}
A.rZ.prototype={
$0(){return A.aa(A.aa(this.a.a.transaction("files","readonly")).objectStore("files"))},
$S:133}
A.t_.prototype={
$1(a){var s,r,q,p,o,n,m,l,k,j=this.a
A.aa(a.delete(j))
s=j+"/"
A.aa(a.delete(A.aa(v.G.IDBKeyRange.bound(s,j+"0"))))
r=this.b
q=r.length
if(q<=1e8){A.aa(a.put(A.my(r),j))
return}p=B.m.iL(q/1e8)
for(o=0;o<p;o=n){n=o+1
m=n*1e8
l=m<q?m:null
k=A.aj(r,o*1e8,l)
l=k.byteLength===J.xe(B.d.gA(k))?k:new Uint8Array(A.ak(k))
A.aa(a.put(l,s+o))}A.aa(a.put(p,j))},
$S:26}
A.rY.prototype={
$1(a){var s,r
A.aa(a)
s=this.a
if((s.a.a&30)!==0)return
r=A.u9(this.b.error)
r=r==null?null:A.n(r.message)
s.d_(new A.cy(r==null?"The browser refused to store data":r))},
$S:26}
A.rX.prototype={
$1(a){A.aa(a)
return this.a.iP()},
$S:26}
A.wB.prototype={
k0(a,b,c){var s=0,r=A.a5(t.H),q,p=2,o=[],n=this,m,l,k,j,i,h,g,f,e
var $async$$3=A.a0(function(d,a0){if(d===1){o.push(a0)
s=p}for(;;)switch(s){case 0:g=new A.wD(n.a,a)
f=n.b
if(f.aH(0,a)){s=1
break}p=4
s=8
return A.C(n.c,$async$$3)
case 8:s=7
return A.C(a0.aI(b,c,new A.wC(f,a,g)),$async$$3)
case 7:m=a0
g.$2("done",m)
p=2
s=6
break
case 4:p=3
e=o.pop()
h=A.au(e)
if(h instanceof A.lI)g.$2("done",null)
else if(h instanceof A.kL){l=h
g.$2("refused",l.a)}else if(t.d.b(h)){k=h
g.$2("failed",k.gfp())}else{j=h
g.$2("failed",A.B(j))}s=6
break
case 3:s=2
break
case 6:f.aH(0,a)
case 1:return A.a3(q,r)
case 2:return A.a2(o.at(-1),r)}})
return A.a4($async$$3,r)},
$3(a,b,c){return this.k0(a,b,c)},
$S:132}
A.wD.prototype={
$2(a,b){return this.a.postMessage([this.b,a,b])},
$S:48}
A.wC.prototype={
$1(a){if(this.a.q(0,this.b))throw A.e(B.c2)
this.c.$2("news",a)},
$S:13}
A.wA.prototype={
$1(a){var s,r,q=t.Cf,p=q.a(A.aa(a).data)
if(0<0||0>=p.length)return A.a(p,0)
s=A.q(A.bm(p[0]))
if(p.length===1){this.b.j(0,s)
return}if(1<0||1>=p.length)return A.a(p,1)
r=A.n(p[1])
if(2<0||2>=p.length)return A.a(p,2)
p=q.a(p[2])
q=this.a
q.a=q.a.fF(new A.wz(this.c,s,r,p),t.H)},
$S:36}
A.wz.prototype={
$1(a){var s=this
return s.a.$3(s.b,s.c,s.d)},
$S:128}
A.lI.prototype={}
A.d0.prototype={
H(a,b){var s,r,q,p,o,n,m
if(b==null)return!1
if(b instanceof A.d0){s=this.a
r=b.a
q=s.length
p=r.length
if(q!==p)return!1
for(o=0,n=0;n<q;++n){m=s[n]
if(!(n<p))return A.a(r,n)
o|=m^r[n]}return o===0}return!1},
gO(a){return A.zz(this.a)},
p(a){return A.Gy(this.a)}}
A.jA.prototype={$ibd:1}
A.jJ.prototype={
M(a){var s,r,q,p,o,n
t.L.a(a)
s=new A.jA()
t.qM.a(s)
r=new Uint32Array(A.ak(A.d([1779033703,3144134277,1013904242,2773480762,1359893119,2600822924,528734635,1541459225],t.t)))
q=new Uint32Array(64)
p=new Uint8Array(64)
o=new Uint32Array(16)
n=new A.lG(r,q,s,B.a5,J.N(B.d.gA(p)),p,o,8)
r=a.length
n.r=r
n.l3(a,0,r)
n.aO()
r=s.a
r.toString
return r}}
A.jK.prototype={
l3(a,b,c){var s,r,q,p,o,n=this
t.L.a(a)
s=n.e
r=n.d
q=r.length
for(p=b;;s=0){o=s+c-p
if(o<q){B.d.N(r,s,o,a,p)
n.e=o
return}B.d.N(r,s,q,a,p)
p+=q-s
n.eV()}},
eV(){var s,r=this,q=r.f,p=r.c,o=B.P===r.b,n=q.$flags|0,m=q.length,l=0
do{s=p.getUint32(l*4,o)
n&2&&A.f(q)
if(!(l<m))return A.a(q,l)
q[l]=s;++l}while(l<m)
r.q6(q)},
aO(){var s,r,q,p,o,n,m,l,k,j=this
if(j.w)return
j.w=!0
if(j.r>1125899906842623)A.l(A.aF("Hashing is unsupported for messages with more than 2^53 bits."))
s=j.d
r=j.e
q=j.e=r+1
s.$flags&2&&A.f(s)
p=s.length
if(!(r>=0&&r<p))return A.a(s,r)
s[r]=128
if(q>p-j.x){B.d.R(s,q,p,0)
j.eV()
r=j.e=0}else r=q
o=j.r*8
n=p-8
B.d.R(s,r,n,0)
m=B.c.I(o,4294967296)
l=o>>>0
s=j.b
r=j.c
q=B.P===s
p=n+4
k=r.$flags|0
if(s===B.a5){k&2&&A.f(r,11)
r.setUint32(n,m,q)
r.setUint32(p,l,q)}else{k&2&&A.f(r,11)
r.setUint32(n,l,q)
r.setUint32(p,m,q)}j.eV()
j.e=0
s=j.a
r=j.le()
if(s.a!=null)A.l(A.be("add may only be called once."))
s.a=new A.d0(r)},
le(){var s,r,q,p,o,n,m
if(this.b===$.yz())return J.eT(B.n.gA(this.y))
s=this.y
r=s.byteLength
q=new Uint8Array(r)
p=J.N(B.d.gA(q))
for(r=s.length,o=p.$flags|0,n=0;n<r;++n){m=s[n]
o&2&&A.f(p,11)
p.setUint32(n*4,m,!1)}return q}}
A.lF.prototype={}
A.lH.prototype={
q6(a){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b=a.length
if(15>=b)return A.a(a,15)
s=this.z
r=this.y
if(7>=r.length)return A.a(r,7)
for(q=s.$flags|0,p=0;p<16;++p){if(!(p<b))return A.a(a,p)
o=a[p]
q&2&&A.f(s)
s[p]=o}for(p=16;p<64;++p){b=s[p-2]
o=s[p-7]
n=s[p-15]
m=s[p-16]
q&2&&A.f(s)
s[p]=((((b>>>17|b<<15)^(b>>>19|b<<13)^b>>>10)>>>0)+o>>>0)+((((n>>>7|n<<25)^(n>>>18|n<<14)^n>>>3)>>>0)+m>>>0)>>>0}l=r[0]
k=r[1]
j=r[2]
i=r[3]
h=r[4]
g=r[5]
f=r[6]
e=r[7]
for(d=l,p=0;p<64;p+=8){c=(e+(((h>>>6|h<<26)^(h>>>11|h<<21)^(h>>>25|h<<7))>>>0)>>>0)+(((h&g^~h&f)>>>0)+(B.q[p]+s[p]>>>0)>>>0)>>>0
i=i+c>>>0
b=d&k
e=c+((((d>>>2|d<<30)^(d>>>13|d<<19)^(d>>>22|d<<10))>>>0)+((b^d&j^k&j)>>>0)>>>0)>>>0
q=p+1
if(!(q<64))return A.a(B.q,q)
c=(f+(((i>>>6|i<<26)^(i>>>11|i<<21)^(i>>>25|i<<7))>>>0)>>>0)+(((i&h^~i&g)>>>0)+(B.q[q]+s[q]>>>0)>>>0)>>>0
j=j+c>>>0
q=e&d
f=c+((((e>>>2|e<<30)^(e>>>13|e<<19)^(e>>>22|e<<10))>>>0)+((q^e&k^b)>>>0)>>>0)>>>0
b=p+2
if(!(b<64))return A.a(B.q,b)
c=(g+(((j>>>6|j<<26)^(j>>>11|j<<21)^(j>>>25|j<<7))>>>0)>>>0)+(((j&i^~j&h)>>>0)+(B.q[b]+s[b]>>>0)>>>0)>>>0
k=k+c>>>0
b=f&e
g=c+((((f>>>2|f<<30)^(f>>>13|f<<19)^(f>>>22|f<<10))>>>0)+((b^f&d^q)>>>0)>>>0)>>>0
q=p+3
if(!(q<64))return A.a(B.q,q)
c=(h+(((k>>>6|k<<26)^(k>>>11|k<<21)^(k>>>25|k<<7))>>>0)>>>0)+(((k&j^~k&i)>>>0)+(B.q[q]+s[q]>>>0)>>>0)>>>0
d=d+c>>>0
q=g&f
h=c+((((g>>>2|g<<30)^(g>>>13|g<<19)^(g>>>22|g<<10))>>>0)+((q^g&e^b)>>>0)>>>0)>>>0
b=p+4
if(!(b<64))return A.a(B.q,b)
c=(i+(((d>>>6|d<<26)^(d>>>11|d<<21)^(d>>>25|d<<7))>>>0)>>>0)+(((d&k^~d&j)>>>0)+(B.q[b]+s[b]>>>0)>>>0)>>>0
e=e+c>>>0
b=h&g
i=c+((((h>>>2|h<<30)^(h>>>13|h<<19)^(h>>>22|h<<10))>>>0)+((b^h&f^q)>>>0)>>>0)>>>0
q=p+5
if(!(q<64))return A.a(B.q,q)
c=(j+(((e>>>6|e<<26)^(e>>>11|e<<21)^(e>>>25|e<<7))>>>0)>>>0)+(((e&d^~e&k)>>>0)+(B.q[q]+s[q]>>>0)>>>0)>>>0
f=f+c>>>0
q=i&h
j=c+((((i>>>2|i<<30)^(i>>>13|i<<19)^(i>>>22|i<<10))>>>0)+((q^i&g^b)>>>0)>>>0)>>>0
b=p+6
if(!(b<64))return A.a(B.q,b)
c=(k+(((f>>>6|f<<26)^(f>>>11|f<<21)^(f>>>25|f<<7))>>>0)>>>0)+(((f&e^~f&d)>>>0)+(B.q[b]+s[b]>>>0)>>>0)>>>0
g=g+c>>>0
b=j&i
k=c+((((j>>>2|j<<30)^(j>>>13|j<<19)^(j>>>22|j<<10))>>>0)+((b^j&h^q)>>>0)>>>0)>>>0
q=p+7
if(!(q<64))return A.a(B.q,q)
c=(d+(((g>>>6|g<<26)^(g>>>11|g<<21)^(g>>>25|g<<7))>>>0)>>>0)+(((g&f^~g&e)>>>0)+(B.q[q]+s[q]>>>0)>>>0)>>>0
h=h+c>>>0
d=c+((((k>>>2|k<<30)^(k>>>13|k<<19)^(k>>>22|k<<10))>>>0)+((k&j^k&i^b)>>>0)>>>0)>>>0}r.$flags&2&&A.f(r)
r[0]=d+l>>>0
r[1]=k+r[1]>>>0
r[2]=j+r[2]>>>0
r[3]=i+r[3]>>>0
r[4]=h+r[4]>>>0
r[5]=g+r[5]>>>0
r[6]=f+r[6]>>>0
r[7]=e+r[7]>>>0}}
A.lG.prototype={}
A.n5.prototype={
ku(a){var s,r,q,p,o,n,m,l,k=this.a,j=t.N,i=A.w(j,j)
k.m(0,"",i)
for(s=B.Q.M(a),r=s.length,q=null,p=0;p<s.length;s.length===r||(0,A.o)(s),++p){o=s[p]
n=B.b.Z(o)
m=n.length
if(m===0||B.b.J(n,"#")||B.b.J(n,";"))continue
if(B.b.J(n,"[")&&B.b.aD(n,"]")&&!B.b.J(o," ")){i=A.w(j,j)
k.m(0,B.b.v(n,1,m-1),i)
q=null
continue}l=B.b.aT(o,"=")
if(q!=null&&B.b.J(o,A.t("\\s",!0,!1,!1)))i.m(0,q,A.B(i.i(0,q))+n)
else if(l>0){q=B.b.Z(B.b.v(o,0,l))
i.m(0,q,B.b.Z(B.b.L(o,l+1)))}}},
aV(a,b){var s,r,q,p,o=this.a.i(0,a),n=o==null?null:o.i(0,b)
if(n==null)return null
s=A.t("^\\$\\{([\\w.]+)[.:](\\w+)\\}$",!0,!1,!1).aW(n)
if(s!=null){o=s.b
r=o.length
if(1>=r)return A.a(o,1)
q=o[1]
q.toString
if(2>=r)return A.a(o,2)
o=o[2]
o.toString
return this.aV(q,o)}try{o=B.k.ak(n,null)
return o}catch(p){if(t.d.b(A.au(p)))return n
else throw p}}}
A.jB.prototype={
kw(a){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d=this,c=new A.cu(a,A.aN(a,0,null),0)
for(s=c.cP(128,222,"map");s>0;--s){if(!J.H(c.aQ(),"trees")){c.el(0)
continue}r=c.cP(144,220,"list")
d.a=new Int32Array(r*4)
for(q=0;q<r;++q){for(p=c.cP(128,222,"map"),o=q*4,n=o+3,m=o+2,l=o+1,k=-1,j=-1,i=!1;p>0;--p){h=c.aQ()
g=c.aQ()
switch(h){case"orig":k=d.hA(g)
break
case"subst":j=d.hA(g)
break
case"prefix_len":f=d.a
g.toString
A.q(g)
f.$flags&2&&A.f(f)
if(!(o<f.length))return A.a(f,o)
f[o]=g
i=!0
break
case"suffix_len":f=d.a
g.toString
A.q(g)
f.$flags&2&&A.f(f)
if(!(l<f.length))return A.a(f,l)
f[l]=g
break
case"prefix_tree":f=d.a
g.toString
A.q(g)
e=g===4294967295?-1:g
f.$flags&2&&A.f(f)
if(!(m<f.length))return A.a(f,m)
f[m]=e
break
case"suffix_tree":f=d.a
g.toString
A.q(g)
e=g===4294967295?-1:g
f.$flags&2&&A.f(f)
if(!(n<f.length))return A.a(f,n)
f[n]=e
break}}if(i)continue
n=d.a
n.$flags&2&&A.f(n)
f=n.length
if(!(o<f))return A.a(n,o)
n[o]=-1
if(!(l<f))return A.a(n,l)
n[l]=k
if(!(m<f))return A.a(n,m)
n[m]=j}}},
gl(a){return this.a.length/4|0},
hA(a){var s,r=4294967296
A:{if(a instanceof A.b9){s=a
break A}if(A.dZ(a)){s=new A.b9(B.c.I(a,r),B.c.B(a,r))
break A}s=A.l(B.co)}return this.c.aY(s,new A.nb(this))},
gqb(){var s,r,q,p,o,n,m,l,k,j
for(s=B.b6.gar(),s=s.gu(s),r=this.c,q=this.b,p=t.V.h("i.E");s.k();){o=s.gn()
n=o.a
m=r.i(0,new A.b9(0,o.b))
if(m!=null){o=A.T(new A.aI(n),p)
B.a.m(q,m,o)}}l=r.i(0,B.aC)
if(l!=null)B.a.m(q,l,B.G)
s=A.w(t.pz,t.x)
for(r=new A.aG(r,A.j(r).h("aG<1,2>")).gu(0);r.k();){p=r.d
k=p.a
j=p.b
if(!(j>=0&&j<q.length))return A.a(q,j)
if(q[j]==null)s.m(0,k,null)}return s},
pa(a){t.tv.a(a).a_(0,new A.nc(this))},
es(a,b,c,d,e){var s,r,q,p,o,n,m,l,k,j,i=this,h=t.L
h.a(b)
h.a(e)
s=a*4
h=i.a
r=h.length
if(!(s>=0&&s<r))return A.a(h,s)
q=h[s]
if(q<0){q=i.b
p=s+1
if(!(p<r))return A.a(h,p)
p=h[p]
o=q.length
if(!(p>=0&&p<o))return A.a(q,p)
n=q[p]
p=s+2
if(!(p<r))return A.a(h,p)
p=h[p]
if(!(p>=0&&p<o))return A.a(q,p)
m=q[p]
if(n==null||m==null||n.length!==d-c)return!1
for(h=n.length,r=b.length,l=0;l<h;++l){q=c+l
if(!(q>=0&&q<r))return A.a(b,q)
if(b[q]!==n[l])return!1}B.a.F(e,m)
return!0}k=c+q
q=s+1
if(!(q<r))return A.a(h,q)
j=d-h[q]
if(k>j)return!1
q=s+2
if(!(q<r))return A.a(h,q)
q=h[q]
if(q>=0&&!i.es(q,b,c,k,e))return!1
A.bc(k,j,b.length)
B.a.F(e,A.aK(b,k,j,A.J(b).c))
h=i.a
r=s+3
if(!(r<h.length))return A.a(h,r)
r=h[r]
return r<0||i.es(r,b,j,d,e)}}
A.nb.prototype={
$0(){var s=this.a.b
B.a.j(s,null)
return s.length-1},
$S:4}
A.nc.prototype={
$2(a,b){var s,r,q
t.pz.a(a)
A.b6(b)
s=this.a
r=s.c.i(0,a)
if(r!=null){s=s.b
if(r>>>0!==r||r>=s.length)return A.a(s,r)
if(s[r]==null){if(b==null)q=null
else q=A.T(new A.aI(b),t.V.h("i.E"))
B.a.m(s,r,q)}}},
$S:127}
A.cq.prototype={
b4(){return"Feature."+this.b}}
A.dg.prototype={
nt(a){var s=this,r=s.d
if(6>=r.length)return A.a(r,6)
if(r[6].b===1===a)return s
r=A.T(r,t.pz)
B.a.m(r,6,new A.b9(0,a?1:0))
return new A.dg(s.a,s.b,s.c,r)}}
A.o6.prototype={
jp(a,b){var s,r=this.b
if(r.a>2e4)r.bi(0)
s=r.i(0,a)
if(s==null){s=new A.o7(this,a,b).$0()
r.m(0,a,s)
r=s}else r=s
return r.nt(b)}}
A.o7.prototype={
$0(){var s,r,q,p,o,n,m,l,k=this.b,j=A.cS(k),i=this.a.a
i=A.b6(i==null?null:i.i(0,k))
s=i==null?B.ez.i(0,k):i
if(s==null)s=j
i=A.eP(k)
r=A.eP(j)
q=A.eP(s)
p=k.length
o=A.eP(A.BM(k,0,p===0?0:1))
if((A.uy(k)?new A.aI(k).gl(0):p)>3)n=(A.uy(k)?new A.aI(k).gl(0):p)-3
else n=0
p=A.eP(A.BM(k,n,A.uy(k)?new A.aI(k).gl(0):p))
n=A.eP(A.Jw(k))
m=this.c?1:0
l=$.x9()
l=l.b.test(k)?1:0
return new A.dg(k,j,s,A.d([i,r,q,o,p,n,new A.b9(0,m),new A.b9(0,l)],t.ue))},
$S:120}
A.b9.prototype={
H(a,b){if(b==null)return!1
return b instanceof A.b9&&b.b===this.b&&b.a===this.a},
gO(a){return this.b},
p(a){return"0x"+B.b.bE(B.c.dh(this.a,16),8,"0")+B.b.bE(B.c.dh(this.b,16),8,"0")}}
A.wF.prototype={
$0(){var s=this.a,r=s.e=A.c4(s.f,s.e,2277735313,289559509),q=$.bn
r=A.c4((q<<31|r>>>1)>>>0,(r<<31|q>>>1)>>>0,1291169091,658871167)
s.e=r
s.b=(s.b^r)>>>0
s.a=(s.a^$.bn)>>>0},
$S:0}
A.wG.prototype={
$0(){var s=this.a,r=s.e=A.c4(s.f,s.e,1291169091,658871167),q=$.bn
r=A.c4((r<<1|q>>>31)>>>0,(q<<1|r>>>31)>>>0,2277735313,289559509)
s.e=r
s.d=(s.d^r)>>>0
s.c=(s.c^$.bn)>>>0},
$S:0}
A.lL.prototype={
au(a){var s,r,q,p,o,n,m,l,k,j,i,h=this,g=h.a
h.c=0;++a
s=g.length
r=0
for(;;){if(!(a<s))return A.a(g,a)
if(!(g[a]!==34))break
A:{q=h.b
p=q.length
if(r+4>p){p=new Uint8Array(p*2)
B.d.a7(p,0,r,q)
h.b=p
r=p}else r=q
o=a+1
n=g[a]
if(n!==92){q=h.c
p=q+1
h.c=p
r.$flags&2&&A.f(r)
if(!(q<r.length))return A.a(r,q)
r[q]=n
r=p
a=o
break A}a=o+1
if(!(o<s))return A.a(g,o)
m=g[o]
if(m!==117){q=h.c
p=q+1
h.c=p
switch(m){case 98:l=8
break
case 102:l=12
break
case 110:l=10
break
case 114:l=13
break
case 116:l=9
break
default:l=m
break}r.$flags&2&&A.f(r)
if(!(q<r.length))return A.a(r,q)
r[q]=l
r=p
break A}k=h.hL(a)
a+=4
if((k&64512)===55296){if(!(a<s))return A.a(g,a)
r=g[a]===92}else r=!1
if(r){k=65536+((k&1023)<<10)+(h.hL(a+2)&1023)
a+=6}if(k<128){r=h.b
q=h.c
p=q+1
h.c=p
r.$flags&2&&A.f(r)
if(!(q<r.length))return A.a(r,q)
r[q]=k
r=p}else if(k<2048){r=h.b
q=h.c
p=h.c=q+1
l=B.c.K(k,6)
r.$flags&2&&A.f(r)
j=r.length
if(!(q<j))return A.a(r,q)
r[q]=(l|192)>>>0
l=p+1
h.c=l
if(!(p<j))return A.a(r,p)
r[p]=k&63|128
r=l}else{r=h.b
q=h.c
p=q+1
l=k&63|128
j=r.$flags|0
if(k<65536){h.c=p
i=B.c.K(k,12)
j&2&&A.f(r)
j=r.length
if(!(q<j))return A.a(r,q)
r[q]=(i|224)>>>0
i=h.c=p+1
q=B.c.K(k,6)
if(!(p<j))return A.a(r,p)
r[p]=q&63|128
q=i+1
h.c=q
if(!(i<j))return A.a(r,i)
r[i]=l
r=q}else{h.c=p
i=B.c.K(k,18)
j&2&&A.f(r)
j=r.length
if(!(q<j))return A.a(r,q)
r[q]=(i|240)>>>0
i=h.c=p+1
q=B.c.K(k,12)
if(!(p<j))return A.a(r,p)
r[p]=q&63|128
q=h.c=i+1
p=B.c.K(k,6)
if(!(i<j))return A.a(r,i)
r[i]=p&63|128
p=q+1
h.c=p
if(!(q<j))return A.a(r,q)
r[q]=l
r=p}}}}return a+1},
hL(a){var s,r,q,p,o,n,m
for(s=a+4,r=this.a,q=r.length,p=a,o=0;p<s;++p){if(!(p<q))return A.a(r,p)
n=r[p]
m=n<58?n-48:(n|32)-87
o=o*16+m}return o},
gl(a){return this.c}}
A.ho.prototype={
i(a,b){var s,r,q,p=null,o=this.b,n=o.length,m=n-1,l=(A.wH(B.l.M(b),0,p).b&m)>>>0,k=t.L,j=this.a
for(;;){if(!(l>=0&&l<n))return A.a(o,l)
s=o[l]
if(!(s!==0))break
A:{r=A.Ay(j,s)
s=k.a(A.aj(j,o[l],r))
if(!J.H(B.k.ak(new A.dX(!1).co(s,0,p,!0),p),b))break A
q=A.dr(j,A.dr(j,r)+1)
o=k.a(A.aj(j,q,A.Az(j,q)))
return B.k.ak(new A.dX(!1).co(o,0,p,!0),p)}l=(l+1&m)>>>0}return p},
gl(a){return this.c}}
A.kv.prototype={
ao(a){return new A.M(this.pR(a),t.Y)},
pR(a){var s=this
return function(){var r=a
var q=0,p=2,o=[],n,m,l,k,j
return function $async$ao(b,c,d){if(c===1){o.push(d)
q=p}for(;;)A:switch(q){case 0:j=r.a
s.l7(j)
s.ma(j)
s.mb(j)
for(n=1;n<j.length;++n){m=j[n]
if(m.x!==!0||!B.bk.q(0,m.a)||!s.hh(j,n))continue
m.x=!1
l=n+1
if(l<j.length)j[l].x=!0}for(n=1;k=n+1,l=j.length,k<l;n=k){if(!(n<l)){A.a(j,n)
q=1
break A}l=!0
if(j[n].x!==!0)if(s.i2(j,n)){if(!(k<j.length)){A.a(j,k)
q=1
break A}l=j[k].x!==!0}if(l)continue
l=j.length
if(!(n<l)){A.a(j,n)
q=1
break A}j[n].x=!0
if(!(k<l)){A.a(j,k)
q=1
break A}j[k].x=!1}case 1:return 0
case 2:return b.c=o.at(-1),3}}}},
i2(a,b){var s,r,q
t.u.a(a)
s=!1
if(b>0){if(!(b<a.length))return A.a(a,b)
if(B.hD.q(0,a[b].a)){r=a.length
if(!(b<r))return A.a(a,b)
if(!a[b].b){q=b-1
if(!(q<r))return A.a(a,q)
if(B.hH.q(0,a[q].a)){if(!(q<a.length))return A.a(a,q)
s=a[q].b}}}}return s},
hh(a,b){var s
t.u.a(a)
s=!1
if(!this.i2(a,b)){if(!(b<a.length))return A.a(a,b)
if(!B.hG.q(0,a[b].a)){if(b>0){s=b-1
if(!(s<a.length))return A.a(a,s)
s=B.bp.q(0,a[s].a)}}else s=!0}return s},
l7(a){var s,r,q,p
t.u.a(a)
for(s=1;r=s+1,q=a.length,r<q;s=r){if(!(s<q))return A.a(a,s)
p=a[s]
q=!1
if(p.x!==!0)if(B.bk.q(0,p.a))if(p.b){q=s-1
if(!(q<a.length))return A.a(a,q)
q=B.bp.q(0,a[q].a)&&this.hh(a,s)}if(q){if(!(r<a.length))return A.a(a,r)
a[r].x=!0}}},
ma(a){var s,r,q,p
t.u.a(a)
s=A.d([],t.sj)
for(r=a.length,q=0;q<a.length;a.length===r||(0,A.o)(a),++q)s.push(a[q].x===!0)
for(p=1;p<a.length;++p)if(a[p].x===!0&&this.mi(a,p,s)){if(!(p<a.length))return A.a(a,p)
a[p].x=!1}},
mi(a,b,c){var s,r,q,p,o,n,m,l
t.u.a(a)
t.DP.a(c)
for(s=b-1,r=c.length,q=a.length,p=0;s>=0;--s){if(!(s<q))return A.a(a,s)
o=a[s].a
for(n=o.length-1;n>=0;--n){m=o[n]
if(m===")"||m==="]")++p
if(m==="("||m==="["){--p
l=p<0}else l=!1
if(l)return!0}if(!(s<r))return A.a(c,s)
if(c[s]&&s>0)return!1}return!1},
mb(a){var s,r,q,p,o
t.u.a(a)
for(s=1;s<a.length;++s){r=a[s]
if(r.x!==!0||!B.bo.q(0,r.a))continue
q=s-1
p=!1
for(;;){if(q>=0){if(!(q<a.length))return A.a(a,q)
r=!(a[q].x===!0&&q>0)}else r=!1
if(!r)break
if(!(q>=0&&q<a.length))return A.a(a,q)
o=a[q].a
if(o==="!"||o==="?")p=!0
else if(B.bo.q(0,o)&&p){if(!(s<a.length))return A.a(a,s)
a[s].x=!1
break}--q}}},
$ib1:1}
A.k1.prototype={
ao(a){return new A.M(this.pN(a),t.Y)},
pN(a){var s=this
return function(){var r=a
var q=0,p=1,o=[],n,m,l,k,j,i,h,g,f,e,d,c,b
return function $async$ao(a0,a1,a2){if(a1===1){o.push(a2)
q=p}for(;;)switch(q){case 0:n=A.Z(r.a,0,t.T),m=J.x(n.a),l=n.b,n=new A.y(m,l,A.j(n).h("y<1>")),k=s.a
case 2:if(!n.k()){q=3
break}j=n.c
j=j>=0?new A.m(l+j,m.gn()):A.l(A.E())
i=j.b
q=B.c.B(j.a,200)===199?4:5
break
case 4:q=6
return a0.b=null,1
case 6:case 5:h=i.a
j=$.yK()
if(j.b.test(h)){i.f=h
i.d="PUNCT"
i.c="punc"
q=2
break}if(i.y){q=2
break}g=i.d==="PROPN"
j=k==null
f=j?null:k.i(0,h)
e=!1
if(f==null)if(i.x===!0)if(!g)if(h.length!==0){e=$.x7()
d=new A.aI(h).gu(0)
if(!d.k())A.l(A.E())
c=A.a7(d.gn())
e=e.b.test(c)}if(e)f=j?null:k.i(0,A.cS(h))
if(typeof f=="string")i.f=f
j=i.f
if(j.length===0)j=i.f=A.cS(h)
e=!1
if(!g)if(j.length!==0){e=$.x7()
d=new A.aI(j).gu(0)
if(!d.k())A.l(A.E())
j=A.a7(d.gn())
j=e.b.test(j)}else j=e
else j=e
if(j){d=new A.aI(i.f).gu(0)
if(!d.k())A.l(A.E())
b=A.a7(d.gn())
i.f=A.cS(b)+B.b.L(i.f,b.length)}q=2
break
case 3:return 0
case 1:return a0.c=o.at(-1),3}}}},
$ib1:1}
A.k0.prototype={
ao(a){return new A.M(this.pM(a),t.Y)},
pM(a){return function(){var s=a
var r=0,q=1,p=[],o,n,m,l,k,j,i
return function $async$ao(b,c,d){if(c===1){p.push(d)
r=q}for(;;)switch(r){case 0:for(o=A.Z(s.a,0,t.T),n=J.x(o.a),m=o.b,o=new A.y(n,m,A.j(o).h("y<1>")),l=s.d;o.k();){k=o.c
k=k>=0?new A.m(m+k,n.gn()):A.l(A.E())
j=k.a
i=k.b
if(i.y){l.m(0,j,new A.m(i.w,i.r))
i.d="CCONJ"
i.c="conjunction/coordinating"
i.f=A.cS(i.a)
i.r="cc"
i.w=j-1}if(i.f==="sum"&&i.d!=="AUX")i.c=i.d="AUX"
if(i.d==="VERB"&&!B.hx.q(0,i.c)&&B.hu.q(0,i.f))i.c="verb/deponent"}return 0
case 1:return b.c=p.at(-1),3}}}},
$ib1:1}
A.oy.prototype={}
A.en.prototype={
cv(a){var s,r=this.c.i(0,a)
A:{if(t.p.b(r)){s=new A.cu(r,A.aN(r,0,null),0).aQ()
break A}s=r
break A}return s},
aE(a){var s,r,q,p=null,o="data",n=this.d.i(0,a),m=p,l=!1,k=p,j=!1
if(t.G.b(n)){s=n.i(0,"type")
if(s==null)r=n.S("type")
else r=!0
if(r)if("<f4"===s){q=n.i(0,"shape")
if(q==null)r=n.S("shape")
else r=!0
if(r){l=t.j.b(q)
if(l){m=n.i(0,o)
if(m==null)r=n.S(o)
else r=!0
if(r)j=t.p.b(m)
k=q}}}}if(j){j=l?m:n.i(0,o)
t.p.a(j)
return new A.oy(J.aq(k,t.S),J.D3(B.d.gA(new Uint8Array(A.ak(j)))))}throw A.e(A.O("The layer "+this.a+" has no matrix "+a+" that can be read",p,p))}}
A.c9.prototype={
cj(a9){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a=null,a0="params",a1="refs",a2=new A.cu(a9,A.aN(a9,0,a),0).aQ(),a3=t.G,a4=a,a5=!1,a6=a,a7=a,a8=!1
if(a3.b(a2)){s=a2.i(0,"nodes")
if(s==null)r=a2.S("nodes")
else r=!0
if(r){r=t.j
if(r.b(s)){q=a2.i(0,"attrs")
if(q==null)p=a2.S("attrs")
else p=!0
if(p){a5=r.b(q)
if(a5){a4=a2.i(0,a0)
if(a4==null)p=a2.S(a0)
else p=!0
if(p)a8=r.b(a4)
a7=q}}a6=s}}}if(a8){a8=a5?a4:a2.i(0,a0)
t.W.a(a8)
for(r=A.Z(a6,0,t.X),p=J.x(r.a),o=r.b,r=new A.y(p,o,A.j(r).h("y<1>")),n=t.mE,m=this.a,l=J.X(a7),k=J.X(a8);r.k();){j=r.c
j=j>=0?new A.m(o+j,p.gn()):A.l(A.E())
i=j.a
h=j.b
g=a
f=!1
e=a
j=!1
if(a3.b(h)){d=h.i(0,"name")
if(d==null)c=h.S("name")
else c=!0
if(c){f=typeof d=="string"
if(f){g=h.i(0,a1)
if(g==null)c=h.S(a1)
else c=!0
if(c)j=a3.b(g)
e=d}}}if(j){b=n.a(f?g:h.i(0,a1))
j=l.i(a7,i)
j.toString
n.a(j)
c=k.i(a8,i)
c.toString
B.a.j(m,new A.en(e,b,j,n.a(c)))}}}else throw A.e(B.cz)},
aq(a){var s=this.a,r=A.J(s)
return new A.a6(s,r.h("r(1)").a(new A.oC(a)),r.h("a6<1>"))}}
A.oC.prototype={
$1(a){return t.Br.a(a).a===this.a},
$S:39}
A.mH.prototype={
kq(a,b,c,d,e){var s,r,q,p,o,n,m,l,k,j=this,i=j.e,h=j.d,g=i*h,f=new Float32Array(g)
for(s=j.b,r=j.c,q=b.length,p=0;p<s;++p){o=((p&4294967288)>>>0)*h+(p&7)
n=p*r
for(m=0;m<r;++m){l=o+m*8
k=n+m
if(!(k>=0&&k<q))return A.a(b,k)
k=b[k]
if(!(l<g))return A.a(f,l)
f[l]=k}}i=a.jH(f,i,h)
j.f!==$&&A.G()
j.f=i},
bA(a,b){var s,r,q,p,o,n,m,l,k,j=this,i=j.e,h=b*i,g=new Float32Array(h)
if(b>0){s=j.f
s===$&&A.k()
s.e9(a,b,g)}r=j.a
if(r==null)return g
for(s=j.b,q=r.length,p=0;p<b;++p){o=p*i
for(n=0;n<s;++n){m=o+n
if(!(m<h))return A.a(g,m)
l=g[m]
if(!(n<q))return A.a(r,n)
k=r[n]
if(!(m<h))return A.a(g,m)
g[m]=l+k}}return g}}
A.hx.prototype={
iB(b2,b3,b4,b5){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7=this,a8=a7.a,a9=a8.bA(b4,b5),b0=a7.e,b1=new Float64Array(b0)
for(s=b2.length,r=a7.b,q=r.length,p=a7.c,o=p.length,n=a7.d,m=a9.length,a8=a8.e,l=0;l<b5;++l){k=l*a8
for(j=0,i=0;i<b0;++i){h=k+1
if(!(k>=0&&k<m))return A.a(a9,k)
g=a9[k]
for(k=h,f=1;f<n;++f,k=h){h=k+1
if(!(k>=0&&k<m))return A.a(a9,k)
e=a9[k]
if(e>g)g=e}if(!(i<b0))return A.a(b1,i)
b1[i]=g
j+=g}d=j/b0
for(c=0,i=0;i<b0;++i){b=b1[i]-d
c+=b*b}a=c/b0+1e-8
a0=Math.sqrt(a)
Math.sqrt(a)
a1=1/a0
a2=b3+l*b0
for(a=b2.$flags|0,i=0;i<b0;++i){a0=a2+i
if(!(a0>=0&&a0<s))return A.a(b2,a0)
a3=b2[a0]
a4=b1[i]
if(!(i<q))return A.a(r,i)
a5=r[i]
if(!(i<o))return A.a(p,i)
a6=p[i]
a&2&&A.f(b2)
b2[a0]=a3+((a4-d)*a1*a5+a6)}}}}
A.lu.prototype={
fU(a2,a3,a4){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a=this.a,a0=a.a,a1=a0.gl(a0)===2
if(a1){s=a0.i(0,0)
r=a0.i(0,1)}else{s=null
r=null}if(!a1)throw A.e(A.be("Pattern matching error"))
q=a.b
a=this.d
p=A.c4(a2.a,a2.b,2277735313,289559509)
o=$.bn
p=A.c4((o<<31|p>>>1)>>>0,(p<<31|o>>>1)>>>0,1291169091,658871167)
o=$.bn
n=(this.b^8)>>>0
p=((p^n)>>>0)+n
if(p>4294967295)o=o+1>>>0
p=p>>>0
m=n+p
l=m>4294967295?o+1>>>0:o
p=A.uH(o,p)
o=$.bn
m=A.uH(l,m>>>0)
l=$.bn
p+=m
a1=p>4294967295?1:0
o=o+l+a1>>>0
p=p>>>0
m+=p
a1=m>4294967295?1:0
B.a.m(a,0,B.c.B(p,s))
B.a.m(a,1,B.c.B(o,s))
B.a.m(a,2,B.c.B(m>>>0,s))
B.a.m(a,3,B.c.B(l+o+a1>>>0,s))
a1=a[0]
if(typeof r!=="number")return A.ab(r)
k=a1*r
j=a[1]*r
i=a[2]*r
h=a[3]*r
for(a=q.length,a1=a3.$flags|0,g=0;g<r;++g){f=a4+g
e=k+g
if(!(e>=0&&e<a))return A.a(q,e)
e=q[e]
d=j+g
if(!(d>=0&&d<a))return A.a(q,d)
d=q[d]
c=i+g
if(!(c>=0&&c<a))return A.a(q,c)
c=q[c]
b=h+g
if(!(b>=0&&b<a))return A.a(q,b)
b=q[b]
a1&2&&A.f(a3)
if(!(f>=0&&f<a3.length))return A.a(a3,f)
a3[f]=e+d+c+b}}}
A.ew.prototype={
kR(a,b,c){var s,r,q,p,o,n,m,l,k,j,i,h,g=this,f=A.d([],t.Ch),e=b.aq("extract_features").gaw(0).cv("columns")
e.toString
e=J.x(t.j.a(e))
while(e.k())f.push(A.IH(e.gn()))
for(e=b.aq("hashembed"),s=J.x(e.a),e=new A.bZ(s,e.b,e.$ti.h("bZ<1>")),r=g.b,q=t.S;e.k();){p=s.gn()
o=p.cv("column")
o.toString
A.q(o)
if(!(o>=0&&o<f.length))return A.a(f,o)
o=f[o]
n=A.af(4,0,!1,q)
m=p.aE("E")
p=p.cv("seed")
p.toString
B.a.j(r,new A.lu(m,A.q(p),o,n))}f=t.Br
l=A.eg(b.aq("static_vectors"),f)
if(l!=null){if(g.a==null)throw A.e(B.cq)
k=l.aE("W")
e=k.a
g.c=A.xh(a,k.b,null,e.i(0,0),e.i(0,1))}e=b.aq("maxout")
j=A.T(e,e.$ti.h("i.E"))
e=b.aq("layernorm")
i=A.T(e,e.$ti.h("i.E"))
e=j.length
if(e!==i.length||e===0)throw A.e(B.aB)
e=A.d([],t.aq)
for(h=0;h<j.length;++h){s=j[h]
if(!(h<i.length))return A.a(i,h)
q=i[h]
p=A.eV(a,s)
o=s.aE("b").a.i(0,1)
s=s.aE("b").a.i(0,0)
e.push(new A.hx(p,q.aE("G").b,q.aE("b").b,o,s))}s=B.a.gE(e)
g.d!==$&&A.G()
g.d=s
e=t.Em.a(B.a.h0(e,1))
g.e!==$&&A.G()
g.e=e
s=s.e
g.r!==$&&A.G()
g.r=s
f=A.eg(b.aq("expand_window"),f)
f=A.dY(f==null?null:f.cv("window_size"))
if(f==null)f=1
g.f!==$&&A.G()
g.f=f
r=r.length
f=g.c==null?0:1
e=B.a.gE(j).aE("W").a
if(e.gD(e)!==(r+f)*s||A.aK(j,1,null,A.J(j).c).aN(0,new A.qe(g)))throw A.e(B.aB)},
fK(a,b){return new A.M(this.q7(t.lE.a(a),t.mA.a(b)),t.Y)},
q7(a,b){var s=this
return function(){var r=a,q=b
var p=0,o=1,n=[],m,l,k,j,i,h,g,f,e,d,c,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0
return function $async$fK(b1,b2,b3){if(b2===1){n.push(b3)
p=o}for(;;)switch(p){case 0:a9=r.length
b0=s.f
b0===$&&A.k()
m=s.e
m===$&&A.k()
l=b0*m.length
k=a9+2*l
j=s.r
j===$&&A.k()
i=new Float32Array(k*j)
h=0
case 2:if(!(h<a9)){p=4
break}g=h+60
f=g<a9?g:a9
e=s.mB(r,h,f)
d=s.d
d===$&&A.k()
d.iB(i,(l+h)*j,e,f-h)
p=5
return b1.b=null,1
case 5:case 3:h=g
p=2
break
case 4:d=m.length,c=0
case 6:if(!(c<m.length)){p=8
break}a0=m[c]
a1=a0.a.d
a2=new Float32Array(A.ak(i))
h=0
case 9:if(!(h<k)){p=11
break}g=h+60
f=g<k?g:k
a3=f-h
e=new Float32Array(a3*a1)
for(a4=h;a4<f;++a4)for(a5=(a4-h)*a1,a6=0;a6<=2*b0;++a6){a7=a4+a6-b0
a8=a5+a6*j
if(a7<0||a7>=k)continue
B.h.N(e,a8,a8+j,a2,a7*j)}a0.iB(i,h*j,e,a3)
p=12
return b1.b=null,1
case 12:case 10:h=g
p=9
break
case 11:case 7:m.length===d||(0,A.o)(m),++c
p=6
break
case 8:q.$1(A.bT(i,l*j,(l+a9)*j))
return 0
case 1:return b1.c=n.at(-1),3}}}},
mB(a,b,c){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d=this
t.lE.a(a)
s=c-b
r=d.d
r===$&&A.k()
q=r.a.d
p=new Float32Array(s*q)
for(r=d.b,o=0;o<s;++o){n=o*q
for(m=r.length,l=b+o,k=0;k<r.length;r.length===m||(0,A.o)(r),++k){j=r[k]
if(!(l<a.length))return A.a(a,l)
i=a[l].d
h=j.c.a
if(!(h<i.length))return A.a(i,h)
j.fU(i[h],p,n)
h=d.r
h===$&&A.k()
n+=h}}g=d.c
if(g==null)return p
m=g.d
f=new Float32Array(m*s)
for(l=d.a,o=0;o<s;++o){l.toString
i=b+o
if(!(i<a.length))return A.a(a,i)
l.fU(a[i].a,f,o*m)}e=g.bA(f,s)
r=r.length
m=d.r
m===$&&A.k()
n=r*m
for(r=g.e,o=0;o<s;++o){l=o*q+n
B.h.N(p,l,l+m,e,o*r)}return p}}
A.qe.prototype={
$1(a){var s,r,q=t.Br.a(a).aE("W").a
q=q.gD(q)
s=this.a
r=s.f
r===$&&A.k()
s=s.r
s===$&&A.k()
return q!==(2*r+1)*s},
$S:39}
A.cu.prototype={
aQ(){var s,r,q,p=this,o=p.cN()
if(o<128)return o
if(o<144)return p.eK(o&15)
if(o<160)return p.eJ(o&15)
if(o<192)return B.j.a3(p.c_(o&31))
if(o>=224)return o-256
switch(o){case 192:s=null
break
case 194:s=!1
break
case 195:s=!0
break
case 196:s=p.c_(p.cN())
break
case 197:s=p.c_(p.cs())
break
case 198:s=p.c_(p.bx())
break
case 202:s=p.b.getFloat32((p.c+=4)-4,!1)
break
case 203:s=p.b.getFloat64((p.c+=8)-8,!1)
break
case 204:s=p.cN()
break
case 205:s=p.cs()
break
case 206:s=p.bx()
break
case 207:r=p.bx()
q=p.bx()
s=r<2097152?r*4294967296+q:new A.b9(r,q)
break
case 208:s=p.b.getInt8(p.c++)
break
case 209:s=p.b.getInt16((p.c+=2)-2,!1)
break
case 210:s=p.b.getInt32((p.c+=4)-4,!1)
break
case 211:s=p.b.getInt32((p.c+=4)-4,!1)*4294967296+p.bx()
break
case 217:s=B.j.a3(p.c_(p.cN()))
break
case 218:s=B.j.a3(p.c_(p.cs()))
break
case 219:s=B.j.a3(p.c_(p.bx()))
break
case 220:s=p.eJ(p.cs())
break
case 221:s=p.eJ(p.bx())
break
case 222:s=p.eK(p.cs())
break
case 223:s=p.eK(p.bx())
break
default:s=A.l(A.O("Unknown MessagePack type "+o,null,null))}return s},
cP(a,b,c){var s=this.cN()
if((s&240)===a)return s&15
if(s===b)return this.cs()
if(s===b+1)return this.bx()
throw A.e(A.O("A "+c+" is missing in the MessagePack data",null,null))},
el(a){var s,r,q,p,o,n,m,l=this
for(s=l.b,r=l.a,q=r.length,p=1;p>0;--p){o=l.c
n=l.c=o+1
if(!(o<q))return A.a(r,o)
m=r[o]
if(m<128||m>=224)continue
if(m<144)p+=(m&15)*2
else if(m<160)p+=m&15
else if(m<192)l.c=n+(m&31)
else A:{if(192===m||194===m||195===m)break A
if(204===m||208===m){l.c=n+1
break A}if(205===m||209===m){l.c=n+2
break A}if(202===m||206===m||210===m){l.c=n+4
break A}if(203===m||207===m||211===m){l.c=n+8
break A}if(196===m||217===m){o=n+1
l.c=o
if(!(n<q))return A.a(r,n)
l.c=o+r[n]
break A}if(197===m||218===m){o=n+2
l.c=o
o=s.getUint16(o-2,!1)
l.c+=o
break A}if(198===m||219===m){o=n+4
l.c=o
o=s.getUint32(o-4,!1)
l.c+=o
break A}if(220===m){o=n+2
l.c=o
p+=s.getUint16(o-2,!1)
break A}if(221===m){o=n+4
l.c=o
p+=s.getUint32(o-4,!1)
break A}if(222===m){o=n+2
l.c=o
p+=s.getUint16(o-2,!1)*2
break A}if(223===m){o=n+4
l.c=o
p+=s.getUint32(o-4,!1)*2
break A}throw A.e(A.O("Unknown MessagePack type "+m,null,null))}}},
cN(){var s=this.a,r=this.c++
if(!(r<s.length))return A.a(s,r)
return s[r]},
cs(){return this.b.getUint16((this.c+=2)-2,!1)},
bx(){return this.b.getUint32((this.c+=4)-4,!1)},
c_(a){var s=this.c,r=s+a
this.c=r
return A.aj(this.a,s,r)},
eJ(a){var s,r=[]
for(s=0;s<a;++s)r.push(this.aQ())
return r},
eK(a){var s,r,q,p=t.X,o=A.w(p,p)
for(p=t.p,s=0;s<a;++s){r=this.aQ()
q=p.b(r)?B.a6.a3(r):r
o.m(0,q,this.aQ())}return o}}
A.oD.prototype={
kI(a,b){var s,r,q,p,o,n=this.a,m=new A.cu(n,A.aN(n,0,null),b),l=m.cP(128,222,"map")
for(n=l*2,s=16;s<n;)s*=2
n=new Uint32Array(s)
this.b!==$&&A.G()
this.b=n
for(r=s-1,q=0;q<l;++q){p=m.c
o=(A.zw(m.aQ())&r)>>>0
for(;;){if(!(o>=0&&o<s))return A.a(n,o)
if(!(n[o]!==0))break
o=(o+1&r)>>>0}n[o]=p
m.el(0)}},
i(a,b){var s,r,q,p,o,n=A.J9(A.eP(b)),m=this.b
m===$&&A.k()
s=m.length-1
r=(A.zw(n)&s)>>>0
q=this.a
for(;;){if(!(r>=0&&r<m.length))return A.a(m,r)
p=m[r]
if(!(p!==0))break
o=new A.cu(q,A.aN(q,0,null),p)
if(J.H(o.aQ(),n))return o.aQ()
r=(r+1&s)>>>0}return null}}
A.qj.prototype={
gl(a){return this.a.length},
fo(){var s,r,q,p,o,n,m,l,k=this
for(s=k.a,r=s.length,q=k.c,p=k.d,o=p.$flags|0,n=q.$flags|0,m=0;m<r;++m){o&2&&A.f(p)
if(!(m<p.length))return A.a(p,m)
p[m]=m
n&2&&A.f(q)
if(!(m<q.length))return A.a(q,m)
q[m]=m}for(l=0;l<=11;++l){for(m=0;r=s.length,m<r;++m)k.ix(m)
for(m=r-1;m>=0;--m)k.ix(m)
if(k.mh())break}k.e=t.DP.a(A.af(s.length,!1,!1,t.v))
for(r=q.length,m=0;m<s.length;++m)if(s[m]===m){p=k.e
if(!(m<r))return A.a(q,m)
B.a.m(p,q[m],!0)}},
ix(a){var s,r,q,p=this.a
if(!(a>=0&&a<p.length))return A.a(p,a)
s=p[a]
p=this.c
r=p.length
if(!(a<r))return A.a(p,a)
q=p[a]
if(!(s>=0&&s<r))return A.a(p,s)
if(q<p[s]){p.$flags&2&&A.f(p)
p[s]=q}p=this.d
r=p.length
if(!(a<r))return A.a(p,a)
q=p[a]
if(!(s<r))return A.a(p,s)
if(q>p[s]){p.$flags&2&&A.f(p)
p[s]=q}},
mh(){var s,r,q,p,o,n,m=A.aR(t.S)
for(s=this.a,r=this.c,q=r.length,p=0;p<s.length;++p)if(s[p]===p){if(!(p<q))return A.a(r,p)
m.j(0,r[p])}for(o=0,p=0;p<s.length;++p){if(!(p>0&&m.q(0,p)||p===s.length-1))continue
for(r=s.length,n=o;n<p;++n){if(!(n>=0&&n<r))return A.a(s,n)
q=s[n]
if(q<o||q>p)return!1}o=p}return!0},
hf(a){return new A.M(this.li(a),t.CC)},
li(a){var s=this
return function(){var r=a
var q=0,p=2,o=[],n,m,l,k
return function $async$hf(b,c,d){if(c===1){o.push(d)
q=p}for(;;)switch(q){case 0:k=s.c
if(!(r>=0&&r<k.length)){A.a(k,r)
q=1
break}n=k[r]
k=s.d
if(!(r<k.length)){A.a(k,r)
q=1
break}m=s.a
case 3:if(!(n<=k[r])){q=5
break}if(n!==r){if(!(n>=0&&n<m.length)){A.a(m,n)
q=1
break}l=m[n]===r}else l=!1
q=l?6:7
break
case 6:q=8
return b.b=n,1
case 8:case 7:case 4:++n
q=3
break
case 5:case 1:return 0
case 2:return b.c=o.at(-1),3}}}},
q5(a){var s,r,q,p,o,n=this
t.CN.a(a)
for(s=n.a,r=n.b,q=0;q<s.length;++q){if(!(q<r.length))return A.a(r,q)
p=r[q]
o=B.b.aT(p,"||")
if(o<0)continue
B.a.m(s,q,n.m7(q,B.b.L(p,o+2),a))
if(!(q<r.length))return A.a(r,q)
B.a.m(r,q,B.b.v(r[q],0,o))}n.fo()},
m7(a,b,c){var s,r,q,p,o,n,m,l,k,j,i
t.CN.a(c)
s=A.aR(t.S)
r=this.a
if(!(a<r.length))return A.a(r,a)
q=t.t
p=A.d([r[a]],q)
o=this.b
for(;p.length!==0;p=n){n=A.d([],q)
for(m=p.length,l=0;l<p.length;p.length===m||(0,A.o)(p),++l)for(k=this.hf(p[l]),j=k.$ti,k=new A.W(k.a(),j.h("W<1>")),j=j.c;k.k();){i=k.b
if(i==null)i=j.a(i)
if(i===a||c.$1(i)||!s.j(0,i))continue
if(i>>>0!==i||i>=o.length)return A.a(o,i)
if(o[i]===b)return i
B.a.j(n,i)}}if(!(a<r.length))return A.a(r,a)
return r[a]}}
A.bE.prototype={
b4(){return"Move."+this.b}}
A.oW.prototype={
gnA(){return this.a-this.Q+this.z.length},
b7(a,b){var s,r,q=this.z,p=q.length
if(b<p){s=p-1-b
if(!(s>=0))return A.a(q,s)
return q[s]}r=this.Q+b-p
return r<this.a?r:-1},
em(a){var s,r=this.y,q=r.length
if(a<q){s=q-1-a
if(!(s>=0))return A.a(r,s)
s=r[s]
r=s}else r=-1
return r},
eu(a){var s
if(a>=0){s=this.f
if(!(a<s.length))return A.a(s,a)
if(s[a]!==1){s=this.b
if(!(a<s.length))return A.a(s,a)
s=s[a]
s=s===!0}else s=!0}else s=!1
return s},
hp(a){var s
if(a>=0){s=this.b
if(!(a<s.length))return A.a(s,a)
s=s[a]
s=s===!1}else s=!1
return s},
iC(a,b){var s,r,q,p=this,o=p.gnA()
if(B.b7===a){if(p.y.length===0)return o>0
s=!1
if(o>=2)if(!p.eu(p.b7(0,0))){s=p.e
r=p.b7(0,0)
if(!(r>=0&&r<s.length))return A.a(s,r)
r=s[r]===0
s=r}return s}if(B.b8===a){s=p.y.length
if(s===0)return!1
if(o!==0){r=!(s===1&&p.hp(p.b7(0,0)))
s=r}else s=!0
return s}if(B.b9===a||B.ba===a){if(p.y.length===0||o===0||p.eu(p.b7(0,0)))return!1
return b!=="subtok"||p.em(0)===p.b7(0,0)-1}if(B.bb===a){if(o<2)return!1
q=p.b7(0,1)
return q===p.b7(0,0)+1&&!p.eu(q)&&!p.hp(q)}},
nJ(a){return this.iC(a,"")},
bA(a,b){var s,r,q,p,o=this
switch(a.a){case 0:o.ia()
break
case 1:s=o.y
if(0>=s.length)return A.a(s,-1)
r=s.pop()
q=o.c
if(!(r<q.length))return A.a(q,r)
if(q[r]<0&&s.length!==0){s=o.e
s.$flags&2&&A.f(s)
if(!(r<s.length))return A.a(s,r)
s[r]=1
B.a.j(o.z,r)}break
case 2:p=o.b7(0,0)
o.hR(p,o.em(0),b)
s=o.e
s.$flags&2&&A.f(s)
if(!(p>=0&&p<s.length))return A.a(s,p)
s[p]=0
s=o.y
if(0>=s.length)return A.a(s,-1)
s.pop()
break
case 3:o.hR(o.em(0),o.b7(0,0),b)
o.ia()
break
case 4:s=o.f
q=o.b7(0,1)
s.$flags&2&&A.f(s)
if(!(q>=0&&q<s.length))return A.a(s,q)
s[q]=1
break}},
ia(){var s=this.z,r=s.length
if(r===0)s=this.Q++
else{if(0>=r)return A.a(s,-1)
s=s.pop()}return B.a.j(this.y,s)},
hR(a,b,c){var s,r,q,p,o=this,n=o.c
if(!(b>=0&&b<n.length))return A.a(n,b)
s=n[b]
if(s>=0){r=s>b?o.r:o.w
if(!(s<r.length))return A.a(r,s)
if(r[s]===b){q=o.x
if(!(b<q.length))return A.a(q,b)
q=q[b]
r.$flags&2&&A.f(r)
r[s]=q}}r=a>b?o.r:o.w
q=o.x
if(!(a>=0&&a<r.length))return A.a(r,a)
p=r[a]
q.$flags&2&&A.f(q)
if(!(b<q.length))return A.a(q,b)
q[b]=p
r.$flags&2&&A.f(r)
r[a]=b
n.$flags&2&&A.f(n)
n[b]=a
B.a.m(o.d,b,c)},
gq0(){var s,r,q,p,o,n,m,l,k=A.d([],t.t)
for(s=this.a,r=this.c,q=r.length,p=0;p<s;++p){if(!(p<q))return A.a(r,p)
o=r[p]
k.push(o<0?p:o)}o=A.d([],t.s)
for(n=this.d,m=n.length,p=0;p<s;++p){if(!(p<q))return A.a(r,p)
if(r[p]<0)l="ROOT"
else{if(!(p<m))return A.a(n,p)
l=n[p]}o.push(l)}s=k.length
r=new Int32Array(s)
k=new A.qj(k,o,r,new Int32Array(s))
k.fo()
return k},
gl(a){return this.a}}
A.wS.prototype={
$2(a,b){var s,r=t.EW
r.a(a)
r.a(b)
r=a.a
s=b.a
return r!==s?s-r:B.b.aj(b.b,a.b)},
$S:112}
A.n8.prototype={
kv(a,b,c){var s,r,q,p,o,n,m,l,k,j=this,i=null,h=b.aq("parser_model").gaw(0),g=b.a,f=h.b,e=f.i(0,"lower")
e.toString
A.q(e)
if(!(e>=0&&e<g.length))return A.a(g,e)
s=g[e]
if(J.H(h.cv("has_upper"),!0)){f=f.i(0,"upper")
f.toString
A.q(f)
if(!(f>=0&&f<g.length))return A.a(g,f)
r=g[f]}else r=i
g=A.eV(a,b.aq("linear").e3(0,new A.n9(r)))
j.c!==$&&A.G()
j.c=g
g=r==null?i:A.eV(a,r)
j.e!==$&&A.G()
j.e=g
q=s.aE("W")
p=q.a
f=p.gl(p)===4
o=i
n=i
m=i
if(f){l=p.i(0,0)
o=p.i(0,1)
n=p.i(0,2)
m=p.i(0,3)}else l=i
if(!f)throw A.e(A.be("Pattern matching error"))
if(l===8){g=g==null?i:g.b
if(g==null)g=o
f=j.a.length
if(typeof g!=="number")return g.bJ()
f=g<f
g=f}else g=!0
if(g)throw A.e(B.cD)
A.q(n)
j.f!==$&&A.G()
j.f=n
A.q(o)
j.r!==$&&A.G()
j.r=o
if(typeof l!=="number")return l.aB()
g=A.xh(a,q.b,i,l*o*n,m)
j.d!==$&&A.G()
j.d=g
g=s.aE("b")
j.w!==$&&A.G()
j.w=g.b
g=s.aE("pad")
j.x!==$&&A.G()
j.x=g.b
k=h.cv("unseen_classes")
if(t.j.b(k))j.b.F(0,J.aq(k,t.S))},
px(a,b,c){var s,r,q,p,o,n,m,l=this.c
l===$&&A.k()
s=new Float32Array(b*l.d)
for(r=0;r<b;++r){q=r*l.d
B.h.N(s,q,q+c,a,r*c)}p=l.bA(s,b)
q=this.d
q===$&&A.k()
o=q.d
if(l.e===o)return q.bA(p,b)
n=new Float32Array(b*o)
for(r=0;r<b;++r){m=r*q.d
B.h.N(n,m,m+l.b,p,r*l.e)}return q.bA(n,b)},
jv(a,b){return new A.M(this.pu(a,t.aF.a(b)),t.Y)},
pu(a,b){var s=this
return function(){var r=a,q=b
var p=0,o=2,n=[],m,l,k,j,i,h,g,f,e,d,c,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8,b9,c0,c1,c2,c3,c4,c5,c6,c7,c8,c9,d0,d1,d2,d3,d4,d5,d6
return function $async$jv(d7,d8,d9){if(d8===1){n.push(d9)
p=o}for(;;)A:switch(p){case 0:d6=s.r
d6===$&&A.k()
m=s.f
m===$&&A.k()
l=d6*m
k=new Float32Array(l)
j=new Int32Array(8)
i=s.e
i===$&&A.k()
h=i==null
g=h?null:i.b
if(g==null)g=d6
f=h?null:i.d
if(f==null)f=d6
e=new Float32Array(f)
d=A.af(5,!1,!1,t.v)
c=s.a
a0=s.b
a1=!h
a2=r.w
a3=a2.length
a4=r.r
a5=a4.length
a6=r.y
a7=r.a
a8=r.z
a9=A.j(a0)
b0=a9.h("c1<1>")
a9=a9.c
b1=1
case 3:if(!!(a6.length===0&&a7-r.Q+a8.length===0)){p=4
break}b2=r.b7(0,0)
b3=a6.length
b4=0<b3?a6[b3-1]:-1
j[0]=b2
j[1]=r.b7(0,1)
j[2]=b4
b3=a6.length
j[3]=1<b3?a6[b3-1-1]:-1
j[4]=2<b3?a6[b3-1-2]:-1
if(b2<0)b3=-1
else{if(!(b2<a5)){A.a(a4,b2)
p=1
break}b3=a4[b2]}j[5]=b3
b3=b4<0
if(b3)b5=-1
else{if(!(b4<a5)){A.a(a4,b4)
p=1
break}b5=a4[b4]}j[6]=b5
if(b3)b3=-1
else{if(!(b4<a3)){A.a(a2,b4)
p=1
break}b3=a2[b4]}j[7]=b3
b3=s.w
b3===$&&A.k()
B.h.a6(k,0,b3)
for(b6=0;b6<8;++b6){b3=j[b6]
if(b3<0){b3=s.x
b3===$&&A.k()
b7=new A.m(b3,0)}else b7=q.$1(b3)
b8=b7.a
b9=b7.b+b6*l
for(b3=b8.length,c0=0;c0<l;++c0){b5=k[c0]
c1=b9+c0
if(!(c1>=0&&c1<b3)){A.a(b8,c1)
p=1
break A}c1=b8[c1]
if(!(c0<l)){A.a(k,c0)
p=1
break A}k[c0]=b5+c1}}for(c2=0,c3=0;c2<d6;++c2){c4=c3+1
if(!(c3>=0&&c3<l)){A.a(k,c3)
p=1
break A}c5=k[c3]
for(c3=c4,c6=1;c6<m;++c6,c3=c4){c4=c3+1
if(!(c3>=0&&c3<l)){A.a(k,c3)
p=1
break A}c7=k[c3]
if(c7>c5)c5=c7}b3=m===1&&c5<0&&a1?0:c5
if(!(c2<f)){A.a(e,c2)
p=1
break A}e[c2]=b3}c8=h?null:i.bA(e,1)
if(c8==null)c8=e
if(a0.a!==0){b3=c8.length
if(0>=b3){A.a(c8,0)
p=1
break}c9=c8[0]
for(c0=1;c0<g;++c0){if(!(c0<b3)){A.a(c8,c0)
p=1
break A}d0=c8[c0]
if(d0<c9)c9=d0}for(b5=new A.c1(a0,a0.r,b0),b5.c=a0.e;b5.k();){c1=b5.d
if(c1==null)c1=a9.a(c1)
c8.$flags&2&&A.f(c8)
if(c1>>>0!==c1||c1>=b3){A.a(c8,c1)
p=1
break A}c8[c1]=c9}}for(d1=0;d1<5;++d1){d2=B.af[d1]
B.a.m(d,d2.a,r.nJ(d2))}for(b3=c8.length,c5=-1,c0=0;b5=c.length,c0<b5;++c0){d3=c[c0]
d2=d3.a
d4=d3.b
b5=d2.a
if(!(b5<5)){A.a(d,b5)
p=1
break A}if(d[b5])b5=d4==="subtok"&&!r.iC(d2,d4)
else b5=!0
if(b5)continue
if(c5>=0){if(!(c0<b3)){A.a(c8,c0)
p=1
break A}b5=c8[c0]
if(!(c5>=0&&c5<b3)){A.a(c8,c5)
p=1
break A}b5=b5>c8[c5]}else b5=!0
if(b5)c5=c0}if(c5<0){B.a.bi(a6)
B.a.bi(a8)
r.Q=a7}else{if(!(c5<b5)){A.a(c,c5)
p=1
break}d5=c[c5]
r.bA(d5.a,d5.b)}p=B.c.B(b1,64)===0?5:6
break
case 5:p=7
return d7.b=null,1
case 7:case 6:++b1
p=3
break
case 4:case 1:return 0
case 2:return d7.c=n.at(-1),3}}}}}
A.n9.prototype={
$1(a){return t.Br.a(a)!==this.a},
$S:39}
A.bF.prototype={}
A.fl.prototype={
io(a){var s=A.b6(this.a.i(0,a))
return s==null?"":s},
hc(a,b,c){return new A.M(this.lb(a,t.nT.a(b),c),t.kI)},
lb(a,b,c){var s=this
return function(){var r=a,q=b,p=c
var o=0,n=1,m=[],l,k,j,i,h,g,f,e,d,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8,b9,c0,c1,c2,c3,c4,c5,c6,c7,c8,c9,d0,d1,d2,d3,d4,d5,d6,d7,d8,d9
return function $async$hc(e0,e1,e2){if(e1===1){m.push(e2)
o=n}for(;;)switch(o){case 0:d9=q.$1("vocab/lookups.bin")
if(d9==null)d9=new Uint8Array(0)
d9=A.DX(d9).jG("lexeme_norm")
l=t.N
s.d!==$&&A.G()
s.d=new A.o6(d9,A.w(l,t.e0))
k=new A.ps(s,q)
j=new A.pp(q)
i=new A.pr(j)
h=new A.po(s,k)
g=new A.pq(h)
d9=r.aV("nlp","pipeline")
d9.toString
f=t.W
e=J.aq(f.a(d9),l)
d9=t.pC.a(r.aV("nlp","disabled"))
d=J.Di(d9==null?B.e:d9)
a0=A.d([],t.cb)
d9=A.j(e),a1=new A.Q(e,e.gl(e),d9.h("Q<z.E>")),a2=s.e,d9=d9.h("z.E"),a3=s.c,a4=t.b9,a5=t.hX,a6=t.S,a7=s.a,a8=t.ja,a9=t.pz,b0=t.s3,b1=s.b,b2=t.f,b3=t.J,b4=0
case 2:if(!a1.k()){o=3
break}b5=a1.d
b6=b5==null?d9.a(b5):b5
if(d.q(0,b6)){o=2
break}b7="components."+b6
b8=A.b6(r.aV(b7,"factory"))
if(b8==null)b8=b6
b5=A.t("_(sm|md|lg)$",!0,!1,!1)
case 4:switch(A.fX(b8,b5,"",0)){case"tok2vec":o=6
break
case"transformer":o=7
break
case"tagger":o=8
break
case"morphologizer":o=9
break
case"senter":o=10
break
case"parser":o=11
break
case"trainable_lemmatizer":o=12
break
case"lemmatizer":o=13
break
case"attribute_ruler":o=14
break
case"frequency_lemmatizer":o=15
break
case"enclitic_splitter":o=16
break
case"token_fix":o=17
break
case"lookup_lemmatizer":o=18
break
case"harmonizer":o=19
break
case"normer":o=20
break
default:o=21
break}break
case 6:b5=j.$1(b6+"/model")
b9=new A.c9(A.d([],b0))
b9.cj(b5)
o=22
return e0.b=null,1
case 22:if(!b9.aq("static_vectors").gW(0))k.$0()
o=23
return e0.b=null,1
case 23:b5=h.$1(b9)
c0=b5.r
c0===$&&A.k()
B.a.j(a3,new A.kw(b5))
b4=c0
o=5
break
case 7:if(!J.H(r.aV("components.transformer.model.get_spans","@span_getters"),"spacy-transformers.strided_spans.v1"))throw A.e(B.cs)
c1=q.$1(b6+"/model.gguf")
if(c1==null)throw A.e(B.cG)
o=24
return e0.b=null,1
case 24:b5=A.nh(c1)
c0=r.aV("components.transformer.model.get_spans","window")
c0.toString
A.q(c0)
c2=r.aV("components.transformer.model.get_spans","stride")
c2.toString
A.q(c2)
c3=A.xi(b5)
b5=A.xJ(b5)
c4=c3.a
c4===$&&A.k()
B.a.j(a3,new A.kF(c3,b5,c0,c2))
b4=c4
o=5
break
case 8:b5=j.$1(b6+"/model")
b9=new A.c9(A.d([],b0))
b9.cj(b5)
c5=i.$1(b6)
b5=c5.i(0,"labels")
b5.toString
c6=J.aq(f.a(b5),l)
c7=J.H(c5.i(0,"overwrite"),!0)
b5=g.$1(b9)
c0=A.eV(b1,b9.aq("softmax").gaw(0))
c2=b9.aq("softmax").gaw(0).aE("W").a.i(0,1)
c3=c6.gl(c6)
if(c0.b<c3)A.l(B.aa)
B.a.j(a3,new A.fo(new A.fj(b5,c0,c2),c3,new A.pg(c7,c6)))
s.f=!0
o=5
break
case 9:b5=j.$1(b6+"/model")
b9=new A.c9(A.d([],b0))
b9.cj(b5)
c5=i.$1(b6)
b5=c5.i(0,"labels_morph")
b5.toString
b2.a(b5)
c0=c5.i(0,"labels_pos")
c0.toString
b2.a(c0)
c2=A.d([],b3)
for(b5=b5.gar(),b5=b5.gu(b5);b5.k();){c3=b5.gn()
c8=c3.a
c9=c3.b
c9.toString
A.n(c9)
c3=B.eK.i(0,c0.i(0,c8))
c2.push(new A.m(c9,c3==null?"":c3))}if(J.H(c5.i(0,"extend"),!0))throw A.e(B.ct)
c7=J.H(c5.i(0,"overwrite"),!0)
b5=g.$1(b9)
c0=A.eV(b1,b9.aq("softmax").gaw(0))
c3=b9.aq("softmax").gaw(0).aE("W").a.i(0,1)
c4=c2.length
if(c0.b<c4)A.l(B.aa)
B.a.j(a3,new A.fo(new A.fj(b5,c0,c3),c4,new A.ph(c2,c7)))
s.r=!0
o=5
break
case 10:b5=j.$1(b6+"/model")
b9=new A.c9(A.d([],b0))
b9.cj(b5)
if(!b9.aq("static_vectors").gW(0)&&k.$0()==null&&e.q(e,"parser")){B.a.j(a2,b6)
o=5
break}c7=J.H(J.al(i.$1(b6),"overwrite"),!0)
b5=g.$1(b9)
c0=A.eV(b1,b9.aq("softmax").gaw(0))
c2=b9.aq("softmax").gaw(0).aE("W").a.i(0,1)
if(c0.b<2)A.l(B.aa)
B.a.j(a3,new A.fo(new A.fj(b5,c0,c2),2,new A.pi(c7)))
o=5
break
case 11:b5=j.$1(b6+"/model")
b9=new A.c9(A.d([],b0))
b9.cj(b5)
B.a.j(a3,new A.kh(A.DD(b1,b9,A.Jp(j.$1(b6+"/moves"))),g.$1(b9),b4))
s.x=!0
o=5
break
case 12:c1=j.$1(b6+"/model")
o=25
return e0.b=null,1
case 25:b9=new A.c9(A.d([],b0))
b9.cj(c1)
c5=i.$1(b6)
o=26
return e0.b=null,1
case 26:b5=g.$1(b9)
c0=A.eV(b1,b9.aq("softmax").gaw(0))
c2=b9.aq("softmax").gaw(0).aE("W").a.i(0,1)
o=27
return e0.b=null,1
case 27:c3=j.$1(b6+"/trees")
d0=new A.jB(new Int32Array(0),A.d([],a8),A.w(a9,a6))
d0.kw(c3)
B.a.j(a0,d0)
d1=r.aV(b7,"backoff")
c3=c5.i(0,"labels")
c3.toString
c3=J.aq(f.a(c3),a6)
c4=A.dY(r.aV(b7,"top_k"))
if(c4==null)c4=1
d2=c5.i(0,"overwrite")
d2=J.H(d2==null?r.aV(b7,"overwrite"):d2,!0)
A:{if(d1==null){d3=null
break A}d4="norm"===d1
if(d4&&e.q(e,"normer")){d3=new A.pj()
break A}if(d4){d3=new A.pk(s)
break A}d3=new A.pl()
break A}B.a.j(a3,new A.kG(new A.fj(b5,c0,c2),d0,c3,c4,d3,d2))
s.w=!0
o=5
break
case 13:d5=A.b6(r.aV(b7,"mode"))
if(d5==null)d5="lookup"
b5=d5==="rule"
if(!b5&&d5!=="lookup")throw A.e(A.O('Lemmas in the way "'+d5+'" are not supported',null,null))
c0=j.$1(b6+"/lookups/lookups.bin")
c2=new A.k8(c0,A.w(l,a6))
c2.h4(c0)
c0=A.b6(a7.i(0,"lang"))
if(c0==null)c0=""
c3=J.H(r.aV(b7,"overwrite"),!0)
c4=new A.kt(c0,b5,c3,c2.jG("lemma_lookup"),A.w(l,a5))
c4.kN(c2,c0,b5,c3)
B.a.j(a3,c4)
s.w=!0
o=5
break
case 14:b5=j.$1(b6+"/patterns")
c0=new A.jl(A.d([],a4))
c0.ks(b5)
B.a.j(a3,c0)
s.r=!0
o=5
break
case 15:b5={}
d6=q.$1(b6+"/table.json")
d7=q.$1(b6+"/lookup.json")
b5.a=b5.b=null
o=d6!=null?28:29
break
case 28:o=30
return e0.aS(A.xG(A.xu(d6,new A.pm(b5))))
case 30:case 29:o=d7!=null?31:32
break
case 31:o=33
return e0.aS(A.xG(A.xu(d7,new A.pn(b5))))
case 33:case 32:B.a.j(a3,new A.jH(b5.b,b5.a,!J.H(r.aV(b7,"overwrite"),!1),!J.H(r.aV(b7,"fallback_priority"),"lemma")))
s.w=!0
o=5
break
case 16:s.y=!0
o=5
break
case 17:B.a.j(a3,new A.kv())
o=5
break
case 18:B.a.j(a3,new A.k1(null))
s.w=!0
o=5
break
case 19:B.a.j(a3,new A.k0())
o=5
break
case 20:o=5
break
case 21:B.a.j(a2,b6)
case 5:o=34
return e0.b=null,1
case 34:o=2
break
case 3:d9=A.w(a9,t.x)
for(l=a0.length,d8=0;d8<a0.length;a0.length===l||(0,A.o)(a0),++d8)d9.F(0,a0[d8].gqb())
o=d9.a!==0?35:36
break
case 35:o=37
return e0.aS(A.xG(A.Bs(j.$1("vocab/strings.json"),d9)))
case 37:for(l=a0.length,d8=0;d8<a0.length;a0.length===l||(0,A.o)(a0),++d8)a0[d8].pa(d9)
case 36:return 0
case 1:return e0.c=m.at(-1),3}}}},
lR(a,b,c){var s,r,q,p,o,n,m,l,k,j
t.a.a(a)
t.L.a(b)
s=c.a
r=new A.pv(s)
q=t.S
p=A.w(q,q)
for(o=A.Z(b,0,q),n=J.x(o.a),m=o.b,o=new A.y(n,m,A.j(o).h("y<1>"));o.k();){l=o.c
l=l>=0?new A.m(m+l,n.gn()):A.l(A.E())
p.m(0,l.b,l.a)}k=new A.pt(this,s)
o=A.d([],t.B0)
for(q=A.Z(b,0,q),n=J.x(q.a),m=q.b,q=new A.y(n,m,A.j(q).h("y<1>"));q.k();){l={}
j=q.c
j=j>=0?new A.m(m+j,n.gn()):A.l(A.E())
l.a=l.b=null
l.b=j.a
l.a=j.b
o.push(new A.pu(l,this,s,r,c,p,k,a).$0())}return o}}
A.pw.prototype={
$1(a){return t.c.a(a).CW},
$S:40}
A.px.prototype={
$1(a){return B.b.aD(t.c.a(a).a,"/config.cfg")},
$S:40}
A.py.prototype={
$2(a,b){t.xS.a(a)
t.c.a(b)
return a==null||b.a.length<a.a.length?b:a},
$S:107}
A.pz.prototype={
$1(a){var s=this.a.i(0,a)
return s==null?null:s.jz()},
$S:75}
A.ps.prototype={
$0(){var s,r,q,p,o,n,m,l,k,j,i,h,g,f=null,e=this.b,d=e.$1("vocab/vectors.cfg")
if(d==null)return f
s=t.f.a(B.k.ak(B.j.a3(d),f))
if(!J.H(s.i(0,"mode"),"floret"))throw A.e(B.cC)
r=this.a
q=r.Q
if(q==null){e=e.$1("vocab/vectors")
e.toString
q=s.i(0,"minn")
q.toString
A.q(q)
p=s.i(0,"maxn")
p.toString
A.q(p)
o=s.i(0,"hash_count")
o.toString
A.q(o)
n=s.i(0,"hash_seed")
n.toString
A.q(n)
m=s.i(0,"bow")
m.toString
A.n(m)
l=s.i(0,"eow")
l.toString
l=new A.i_(e,q,p,o,n,m,A.n(l))
k=A.aN(e,0,f)
if(6>=e.length)return A.a(e,6)
j=e[6]>1
i=j?k.getUint32(8,!0):k.getUint16(8,!0)
q=(j?12:10)+i
l.x=q
h=B.a6.a3(A.aj(e,j?12:10,q))
g=A.t("'shape': \\((\\d+), (\\d+)\\)",!0,!1,!1).aW(h)
if(g==null||!B.b.q(h,"'<f4'")||B.b.q(h,"'fortran_order': True"))A.l(B.ck)
e=g.b
if(1>=e.length)return A.a(e,1)
q=e[1]
q.toString
l.y=A.cm(q,f)
if(2>=e.length)return A.a(e,2)
e=e[2]
e.toString
l.z=A.cm(e,f)
l.w=k
r.Q=l
e=l}else e=q
return e},
$S:103}
A.pp.prototype={
$1(a){var s=this.a.$1(a)
return s==null?A.l(A.O("The package has no file "+a,null,null)):s},
$S:100}
A.pr.prototype={
$1(a){return t.f.a(B.k.ak(B.j.a3(this.a.$1(a+"/cfg")),null))},
$S:59}
A.po.prototype={
$1(a){var s=!a.aq("static_vectors").gu(0).k()?null:this.b.$0()
return A.EI(this.a.b,a,s)},
$S:97}
A.pq.prototype={
$1(a){return!a.aq("hashembed").gu(0).k()?null:this.a.$1(a)},
$S:93}
A.pg.prototype={
$2(a,b){if(this.a||a.c.length===0)a.c=this.b.i(0,b)},
$S:43}
A.ph.prototype={
$2(a,b){var s,r,q=this.a
if(!(b<q.length))return A.a(q,b)
s=q[b]
r=s.a
q=!this.b
if(!q||a.e.length===0)a.e=r==="_"?"":r
if(!q||a.d.length===0)a.d=s.b},
$S:43}
A.pi.prototype={
$2(a,b){if(this.a||a.x==null)a.x=b===1},
$S:43}
A.pj.prototype={
$1(a){var s=A.cS(a.a)
s=A.Y(s,"v","u")
return A.Y(s,"j","i")},
$S:8}
A.pk.prototype={
$1(a){var s=this.a.d
s===$&&A.k()
return s.jp(a.a,a.b).c},
$S:8}
A.pl.prototype={
$1(a){return a.a},
$S:8}
A.pm.prototype={
$1(a){return this.a.b=a},
$S:64}
A.pn.prototype={
$1(a){return this.a.a=a},
$S:64}
A.pA.prototype={
$1(a){return null},
$S:70}
A.pv.prototype={
$1(a){var s=this.a
if(!(a>=0&&a<s.length))return A.a(s,a)
return s[a].y?a-1:a},
$S:2}
A.pt.prototype={
$5(a,b,c,d,e){var s,r,q,p=this.b
if(!(a>=0&&a<p.length))return A.a(p,a)
s=p[a]
p=this.a
r=p.w?s.f:null
p=p.r&&s.d.length!==0?s.d:null
q=s.e
return new A.bF(r,p,q,c,d)},
$S:86}
A.pu.prototype={
$0(){var s,r,q,p,o,n,m,l=this,k=null,j=l.a,i=j.a,h=i+1,g=l.c,f=g.length
if(h<f){if(!(h>=0))return A.a(g,h)
s=g[h].y}else s=!1
h=l.b
if(h.x){r=l.d
if(!(i>=0&&i<f))return A.a(g,i)
q=r.$1(g[i].w)
i=j.a
if(!(i>=0&&i<g.length))return A.a(g,i)
f=g[i]
p=f.r
if(q===i&&f.w!==i){o=l.e.d.i(0,i+1)
if(o==null)o=new A.m(j.a,"ROOT")
n=o.b
q=r.$1(o.a)
p=q===j.a?"ROOT":n}q=l.f.i(0,q)}else{p=k
q=p}i=l.r
f=j.a
r=l.w
j=j.b
if(!(j>=0&&j<r.length))return A.a(r,j)
r=r[j]
if(s){m=f+1
if(!(m>=0&&m<g.length))return A.a(g,m)
g=g[m]
h=h.x
if(!h)j=k
h=h?g.r:k
h=i.$5(m,g.a,j,h,k)
j=h}else j=k
return i.$5(f,r,q,p,j)},
$S:82}
A.mI.prototype={
kr(a,b,c,a0){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e=this,d=A.d([],t.iz)
for(s=A.Z(e.b,0,t.N),r=J.x(s.a),q=s.b,s=new A.y(r,q,A.j(s).h("y<1>")),p=a0==null,o=e.a,n=e.c;s.k();){m=s.c
m=m>=0?new A.m(q+m,r.gn()):A.l(A.E())
l=m.a
k=m.b
B.a.j(n,d.length)
j=o.y?A.Jm(k):A.Bk(k)
i=o.y?A.IB(j):-1
m=i<0
h=m?j:B.b.v(j,0,i)
if(m){if(!(l>=0&&l<c.length))return A.a(c,l)
g=c[l]}else g=!1
f=new A.bf(h,g)
if(p)h=null
else{if(!(l>=0&&l<a0.length))return A.a(a0,l)
h=a0[l]}f.x=h
B.a.j(d,f)
if(m)continue
m=B.b.L(j,i)
if(!(l>=0&&l<c.length))return A.a(c,l)
m=new A.bf(m,c[l])
m.y=!0
m.x=p&&null
B.a.j(d,m)}e.d!==$&&A.G()
e.d=new A.na(d,A.w(t.S,t.jr))
s=e.i6()
r=s.a()
e.e!==$&&A.G()
e.e=new A.W(r,s.$ti.h("W<1>"))},
i6(){return new A.M(this.nm(),t.Y)},
nm(){var s=this
return function(){var r=0,q=2,p=[],o,n,m,l,k,j,i,h
return function $async$i6(a,b,c){if(b===1){p.push(c)
r=q}for(;;)switch(r){case 0:h=s.d
h===$&&A.k()
if(h.a.length===0){r=1
break}o=s.a
n=o.d
n===$&&A.k()
m=A.d([],t.cc)
for(l=h.a,k=l.length,j=0;j<l.length;l.length===k||(0,A.o)(l),++j){i=l[j]
m.push(n.jp(i.a,i.b))}h.b=t.lE.a(m)
r=3
return a.b=null,1
case 3:o=o.c,n=o.length,j=0
case 4:if(!(j<o.length)){r=6
break}r=7
return a.aS(o[j].ao(h))
case 7:case 5:o.length===n||(0,A.o)(o),++j
r=4
break
case 6:case 1:return 0
case 2:return a.c=p.at(-1),3}}}}}
A.k8.prototype={
h4(a){var s,r=this.a,q=new A.cu(r,A.aN(r,0,null),0),p=r.length===0?0:q.cP(128,222,"map")
r=this.b
for(;p>0;--p){s=q.aQ()
s.toString
r.m(0,A.n(s),q.c)
q.el(0)}},
jG(a){var s,r,q=this.b.i(0,a)
A:{s=null
if(q!=null){s=this.a
r=new A.oD(s)
r.kI(s,q)
s=r
break A}break A}return s},
au(a){var s,r=this.b.i(0,a)
A:{if(r!=null){s=this.a
s=new A.cu(s,A.aN(s,0,null),r).aQ()
s.toString
t.mE.a(s)
break A}s=B.b4
break A}return s}}
A.lE.prototype={
j0(a){var s=t.pC.a(this.b.i(0,a))
s=s==null?null:J.aq(s,t.N)
return s==null?B.t:s},
pe(a){var s,r,q,p,o,n,m,l=t.s,k=A.d([],l),j=A.d([],l),i=A.d([],l)
for(l=this.c,s=l.length,r=this.a,q=a.length,p=0;p<l.length;l.length===s||(0,A.o)(l),++p){o=l[p]
n=o.a
if(!B.b.aD(a,n))continue
m=B.b.v(a,0,q-n.length)+o.b
if(m.length===0)continue
if(r.q(0,m))o=k
else{o=$.yH()
o=o.b.test(m)?i:j}B.a.j(o,m)}return new A.aD(k,j,i)}}
A.kt.prototype={
kN(a,b,c,d){var s,r,q,p,o,n,m,l
if(!c)return
s=a.au("lemma_index")
r=a.au("lemma_exc")
q=a.au("lemma_rules")
for(p=this.e,o=0;o<18;++o){n=B.b0[o]
m=A.eP(n)
l=m.a
if(l<2097152)m=l*4294967296+m.b
p.m(0,n,A.Fn(s.i(0,m),r.i(0,m),q.i(0,m)))}},
ao(a){return new A.M(this.pP(a),t.Y)},
pP(a){var s=this
return function(){var r=a
var q=0,p=1,o=[],n,m,l,k,j,i,h,g,f
return function $async$ao(b,c,d){if(c===1){o.push(d)
q=p}for(;;)switch(q){case 0:n=A.Z(r.a,0,t.T),m=J.x(n.a),l=n.b,n=new A.y(m,l,A.j(n).h("y<1>")),k=!s.c,j=s.a==="fr",i=!s.b
case 2:if(!n.k()){q=3
break}h=n.c
h=h>=0?new A.m(l+h,m.gn()):A.l(A.E())
g=h.b
if(!k||g.f.length===0){if(i)f=s.eE(g.a)
else f=j?s.mc(g):s.ld(g)
g.f=f}q=B.c.B(h.a,200)===199?4:5
break
case 4:q=6
return b.b=null,1
case 6:case 5:q=2
break
case 3:return 0
case 1:return b.c=o.at(-1),3}}}},
eE(a){var s,r,q,p,o=this.d,n=o==null?null:o.i(0,a)
A:{if(typeof n=="string"){o=n
break A}s=null
o=!1
if(t.j.b(n)){r=J.X(n)
q=r.gl(n)>=1
if(q){s=r.i(n,0)
o=typeof s=="string"}}else q=!1
if(o){p=A.n(q?s:J.al(n,0))
o=p
break A}o=a
break A}return o},
ld(a){var s,r,q,p,o,n,m="VerbForm",l=a.d.toLowerCase(),k=a.a,j=A.cS(k)
if(B.a.q(B.aZ,l))return j
if(this.a==="en"){s=A.Bq(a.e)
if(!(l==="noun"&&s.i(0,"Number")==="Sing"))s=l==="verb"&&s.i(0,m)==="Fin"&&s.i(0,"Tense")==="Pres"&&s.i(0,"Number")==null||s.i(0,m)==="Inf"||s.i(0,m)==="None"||s.i(0,"Degree")==="Pos"
else s=!0}else s=!1
if(s)return j
r=this.e.i(0,l)
if(r!=null)if(r.a.a===0){s=r.b
s=s.gW(s)&&r.c.length===0}else s=!1
else s=!0
if(s)return l==="propn"?k:j
q=r.pe(j)
s=t.N
p=A.hu(q.a,s)
p.F(0,q.b)
o=A.T(p,A.j(p).c)
for(p=J.x(r.j0(j));p.k();){n=p.gn()
if(!B.a.q(o,n))B.a.ja(o,0,n)}s=A.T(o,s)
B.a.F(s,q.c)
s.push(k)
return B.a.gE(s)},
mc(a){var s,r,q,p,o,n,m,l,k,j,i=a.d.toLowerCase(),h=a.a,g=A.cS(h)
if(B.a.q(B.aZ,i))return g
if(!$.C8().q(0,i))return this.eE(h)
s=this.e.i(0,i)
h=s.a
if(h.q(0,g))return g
r=s.j0(g)
q=J.X(r)
if(q.gl(r)>=1)return q.i(r,0)
for(q=s.c,p=q.length,o=g.length,n=null,m=0;m<q.length;q.length===p||(0,A.o)(q),++m){l=q[m]
k=l.a
if(!B.b.aD(g,k))continue
j=B.b.v(g,0,o-k.length)+l.b
if(j.length===0)continue
if(!h.q(0,j)){l=$.yH()
l=!l.b.test(j)}else l=!0
if(l)return j
if(n==null)n=j}return n==null?this.eE(g):n},
$ib1:1}
A.jH.prototype={
ao(a){return new A.M(this.pK(a),t.Y)},
pK(a){var s=this
return function(){var r=a
var q=0,p=1,o=[],n,m,l,k,j,i,h,g
return function $async$ao(b,c,d){if(c===1){o.push(d)
q=p}for(;;)switch(q){case 0:n=A.Z(r.a,0,t.T),m=J.x(n.a),l=n.b,n=new A.y(m,l,A.j(n).h("y<1>")),k=!s.c
case 2:if(!n.k()){q=3
break}j=n.c
j=j>=0?new A.m(l+j,m.gn()):A.l(A.E())
i=j.b
if(!k||i.f.length===0){h=A.cS(i.a)
g=s.lc(h,i)
i.f=g==null?s.mP(h,i):g}q=B.c.B(j.a,200)===199?4:5
break
case 4:q=6
return b.b=null,1
case 6:case 5:q=2
break
case 3:return 0
case 1:return b.c=o.at(-1),3}}}},
mP(a,b){var s,r=b.f,q=r.length!==0&&r!==b.a
if(this.d){r=this.b
s=r==null?null:r.i(0,a)
if(typeof s=="string")return s}return q?b.f:b.a},
lc(a,b){var s,r,q,p,o,n,m,l,k,j,i,h="frequency",g=this.a,f=g==null?null:g.i(0,a)
if(!t.j.b(f)||J.cV(f))return null
s=J.aq(f,t.f)
g=t.N
g=A.ht(A.Bq(b.e),g,g)
g.m(0,"upos",b.d)
for(r=t.bk,q=0;q<16;++q,s=o){p=B.dI[q]
o=A.d([],r)
for(n=J.x(s);n.k();){m=n.gn()
l=m.i(0,p)
if(l==null)l=""
k=g.i(0,p)
if(J.H(l,k==null?"":k))o.push(m)}if(o.length===0)break}g=J.ae(s)
j=g.gE(s)
for(g=g.gu(s);g.k();){i=g.gn()
r=i.i(0,h)
r.toString
A.eL(r)
o=j.i(0,h)
o.toString
if(r>A.eL(o))j=i}g=j.i(0,"lemma")
g.toString
return A.n(g)},
$ib1:1}
A.jl.prototype={
ks(a9){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5=null,a6="patterns",a7="index",a8=new A.cu(a9,A.aN(a9,0,a5),0).aQ()
a8.toString
s=t.W
a8=J.x(s.a(a8))
r=t.G
q=t.j
p=t.mE
o=t.N
n=t.ye
m=this.a
l=t.n7
while(a8.k()){k=a8.gn()
j=a5
i=!1
h=a5
g=a5
f=!1
if(r.b(k)){e=k.i(0,a6)
if(e==null)d=k.S(a6)
else d=!0
if(d)if(q.b(e)){c=k.i(0,"attrs")
if(c==null)d=k.S("attrs")
else d=!0
if(d){i=r.b(c)
if(i){j=k.i(0,a7)
if(j==null)d=k.S(a7)
else d=!0
if(d)f=A.dZ(j)
g=c}}h=e}}if(f){b=A.q(i?j:k.i(0,a7))
f=A.d([],l)
for(d=J.x(h);d.k();){a=d.gn()
a0=A.d([],n)
a.toString
a1=J.x(s.a(a))
while(a1.k()){a2=a1.gn()
a2.toString
a0.push(A.Fl(p.a(a2)))}f.push(a0)}d=A.w(o,o)
for(a0=g.gar(),a0=a0.gu(a0);a0.k();){a1=a0.gn()
a3=a1.a
a4=a1.b
a1=A.Dp(a3)
a4.toString
d.m(0,a1,A.n(a4))}B.a.j(m,new A.aD(f,d,b))}}},
ao(a){return new A.M(this.pJ(a),t.Y)},
pJ(a){var s=this
return function(){var r=a
var q=0,p=2,o=[],n,m,l,k,j,i,h,g,f,e,d,c,b,a0,a1,a2,a3,a4
return function $async$ao(a5,a6,a7){if(a6===1){o.push(a7)
q=p}for(;;)A:switch(q){case 0:a3=r.a
a4=A.d([],t.hC)
n=s.a,m=t.sl,l=0
case 3:if(!(l<a3.length)){q=5
break}for(k=A.Z(n,0,m),j=J.x(k.a),i=k.b,k=new A.y(j,i,A.j(k).h("y<1>"));k.k();){h=k.c
h=h>=0?new A.m(i+h,j.gn()):A.l(A.E())
g=h.a
for(h=J.x(h.b.a);h.k();){f=h.gn()
e=J.X(f)
if(l+e.gl(f)>a3.length)continue
d=!0
c=0
for(;;){if(!(d&&c<e.gl(f)))break
b=e.i(f,c)
a0=l+c
if(!(a0<a3.length)){A.a(a3,a0)
q=1
break A}d=b.pc(a3[a0]);++c}if(d)B.a.j(a4,new A.m(g,l))}}q=B.c.B(l,200)===199?6:7
break
case 6:q=8
return a5.b=null,1
case 8:case 7:case 4:++l
q=3
break
case 5:B.a.ah(a4,new A.mK())
for(m=a4.length,a1=0;a1<a4.length;a4.length===m||(0,A.o)(a4),++a1){k=a4[a1]
g=k.a
if(!(g>=0&&g<n.length)){A.a(n,g)
q=1
break A}a2=n[g]
k=k.b+a2.c
if(!(k>=0&&k<a3.length)){A.a(a3,k)
q=1
break A}a2.b.a_(0,new A.mL(a3[k]))}case 1:return 0
case 2:return a5.c=o.at(-1),3}}}},
$ib1:1}
A.mK.prototype={
$2(a,b){var s,r=t.m
r.a(a)
r.a(b)
r=a.a
s=b.a
return r!==s?r-s:a.b-b.b},
$S:81}
A.mL.prototype={
$2(a,b){var s,r=this
A.n(a)
A.n(b)
switch(a){case"TAG":r.a.c=b
break
case"POS":r.a.d=b
break
case"MORPH":s=b==="_"?"":b
r.a.e=s
break
case"LEMMA":r.a.f=b
break
case"DEP":r.a.r=b
break}},
$S:79}
A.eE.prototype={
kY(a){a.a_(0,new A.tK(this))},
pc(a){return B.a.bk(this.a,new A.tL(a))}}
A.tK.prototype={
$2(a,b){var s
A:{if("ORTH"===a||"TEXT"===a){s=new A.tA()
break A}if("LOWER"===a){s=new A.tB()
break A}if("TAG"===a){s=new A.tC()
break A}if("POS"===a){s=new A.tD()
break A}if("DEP"===a){s=new A.tE()
break A}if("LEMMA"===a){s=new A.tF()
break A}if("IS_SPACE"===a){s=new A.tG()
break A}if("IS_PUNCT"===a){s=new A.tH()
break A}s=A.l(A.O("A rule of the pipeline looks at "+A.B(a)+", which is not supported",null,null))}if(!t.G.b(b)){B.a.j(this.a.a,new A.tI(s,b))
return}b.a_(0,new A.tJ(this.a,s))},
$S:23}
A.tA.prototype={
$1(a){return a.a},
$S:8}
A.tB.prototype={
$1(a){return A.cS(a.a)},
$S:8}
A.tC.prototype={
$1(a){return a.c},
$S:8}
A.tD.prototype={
$1(a){return a.d},
$S:8}
A.tE.prototype={
$1(a){return a.r},
$S:8}
A.tF.prototype={
$1(a){return a.f},
$S:8}
A.tG.prototype={
$1(a){var s=$.x9()
return s.b.test(a.a)},
$S:16}
A.tH.prototype={
$1(a){var s=$.yK()
return s.b.test(a.a)},
$S:16}
A.tI.prototype={
$1(a){return J.H(this.a.$1(t.T.a(a)),this.b)},
$S:16}
A.tJ.prototype={
$2(a,b){var s,r=this
switch(a){case"IN":s=new A.tx(b,r.b).$0()
break
case"NOT_IN":s=new A.ty(b,r.b).$0()
break
case"REGEX":s=new A.tz(b,r.b).$0()
break
default:s=A.l(A.O("Rules of the pipeline with "+A.B(a)+" are not supported",null,null))}B.a.j(r.a.a,s)},
$S:23}
A.tx.prototype={
$0(){var s=this.a
s.toString
return new A.tw(A.hu(t.W.a(s),t.X),this.b)},
$S:44}
A.tw.prototype={
$1(a){return this.a.q(0,this.b.$1(t.T.a(a)))},
$S:16}
A.ty.prototype={
$0(){var s=this.a
s.toString
return new A.tv(A.hu(t.W.a(s),t.X),this.b)},
$S:44}
A.tv.prototype={
$1(a){return!this.a.q(0,this.b.$1(t.T.a(a)))},
$S:16}
A.tz.prototype={
$0(){var s=this.a
s.toString
return new A.tu(A.t(A.n(s),!0,!1,!0),this.b)},
$S:44}
A.tu.prototype={
$1(a){var s=A.n(this.b.$1(t.T.a(a)))
return this.a.b.test(s)},
$S:16}
A.tL.prototype={
$1(a){return t.C3.a(a).$1(this.a)},
$S:215}
A.kw.prototype={
ao(a){var s=a.b
s===$&&A.k()
return this.a.fK(s,new A.pe(a))},
$ib1:1}
A.pe.prototype={
$1(a){return this.a.c=a},
$S:25}
A.fj.prototype={
fD(a,b){return new A.M(this.pQ(a,t.bP.a(b)),t.Y)},
pQ(a,b){var s=this
return function(){var r=a,q=b
var p=0,o=1,n=[],m,l,k,j,i,h,g,f,e,d,c,a0,a1,a2,a3
return function $async$fD(a4,a5,a6){if(a5===1){n.push(a6)
p=o}for(;;)switch(p){case 0:a2=A.lr()
a3=s.c
p=2
return a4.aS(A.Bd(r,s.a,a3,new A.pb(a2)))
case 2:m=r.a.length
l=s.b
k=l.b>5000?12:60
j=l.e,i=l.d,h=0
case 3:if(!(h<m)){p=5
break}g=h+k
f=g<m?g:m
e=f-h
d=new Float32Array(e*i)
for(c=h;c<f;++c){a0=(c-h)*i
a1=a2.b
if(a1===a2)A.l(A.jX(""))
B.h.N(d,a0,a0+a3,a1,c*a3)}q.$4(h,f,l.bA(d,e),j)
p=6
return a4.b=null,1
case 6:case 4:h=g
p=3
break
case 5:return 0
case 1:return a4.c=n.at(-1),3}}}}}
A.pb.prototype={
$1(a){return this.a.b=a},
$S:25}
A.fo.prototype={
ao(a){return this.a.fD(a,new A.pL(this,a))},
$ib1:1}
A.pL.prototype={
$4(a,b,c,d){var s,r,q,p
for(s=this.b.a,r=this.a,q=r.a.b.b,r=r.c,p=a;p<b;++p){if(!(p<s.length))return A.a(s,p)
r.$2(s[p],A.AC(c,(p-a)*d,q))}},
$S:72}
A.kG.prototype={
ao(a){return this.a.fD(a,new A.qk(this,a))},
$ib1:1}
A.qk.prototype={
$4(a0,a1,a2,a3){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a=null
for(s=t.t,r=this.a,q=r.c,p=r.b,o=t.V.h("i.E"),n=r.d,m=this.b.a,l=!r.f,r=r.e,k=a0;k<a1;++k){if(!(k<m.length))return A.a(m,k)
j=m[k]
if(j.f.length!==0&&l)continue
i=(k-a0)*a3
h=j.a
g=a
f=0
for(;;){if(!(f<n&&f<q.gl(q)&&g==null))break
e=A.AC(a2,i,q.gl(q))
d=q.i(0,e)
c=A.T(new A.aI(h),o)
b=A.d([],s)
g=p.es(d,c,0,c.length,b)?A.bv(b,0,a):a
d=i+e
a2.$flags&2&&A.f(a2)
if(!(d>=0&&d<a2.length))return A.a(a2,d)
a2[d]=-1/0;++f}if(g==null)g=r==null?a:r.$1(j)
if(g!=null)j.f=g}},
$S:72}
A.kh.prototype={
ao(a){return new A.M(this.pO(a),t.Y)},
pO(a){var s=this
return function(){var r=a
var q=0,p=2,o=[],n,m,l,k,j,i,h,g,f,e,d,c,b,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9
return function $async$ao(b0,b1,b2){if(b1===1){o.push(b2)
q=p}for(;;)A:switch(q){case 0:a6=r.a
a7=a6.length
a8=A.lr()
a9=s.c
q=3
return b0.aS(A.Bd(r,s.b,a9,new A.oT(a8)))
case 3:n=A.d([],t.qs)
m=s.a,l=0
case 4:if(!(l<a7)){q=6
break}k=l+60
j=k<a7?k:a7
i=a8.b
if(i===a8)A.l(A.jX(""))
B.a.j(n,m.px(A.bT(i,l*a9,j*a9),j-l,a9))
q=7
return b0.b=null,1
case 7:case 5:l=k
q=4
break
case 6:a9=A.d([],t.r_)
for(i=a6.length,h=0;h<a6.length;a6.length===i||(0,A.o)(a6),++h)a9.push(a6[h].x)
i=t.t
g=A.d([],i)
i=A.d([],i)
f=new Int32Array(a7)
B.C.R(f,0,a7,-1)
e=A.af(a7,"",!1,t.N)
d=new Uint8Array(a7)
c=new Uint8Array(a7)
b=new Int32Array(a7)
B.C.R(b,0,a7,-1)
a0=new Int32Array(a7)
B.C.R(a0,0,a7,-1)
a1=new Int32Array(a7)
B.C.R(a1,0,a7,-1)
a2=new A.oW(a7,a9,f,e,d,c,b,a0,a1,g,i)
q=8
return b0.aS(m.jv(a2,new A.oU(s,n)))
case 8:a3=a2.gq0()
for(a9=a3.a,a4=0;a4<a7;++a4){if(!(a4<a6.length)){A.a(a6,a4)
q=1
break A}if(a6[a4].y){if(!(a4<a9.length)){A.a(a9,a4)
q=1
break A}m=a9[a4]===a4}else m=!1
if(m)B.a.m(a9,a4,a4-1)}a3.fo()
a3.q5(new A.oV(a6))
for(m=A.Z(a6,0,t.T),i=J.x(m.a),g=m.b,m=new A.y(i,g,A.j(m).h("y<1>")),f=a3.b;m.k();){e=m.c
e=e>=0?new A.m(g+e,i.gn()):A.l(A.E())
a4=e.a
a5=e.b
if(!(a4>=0&&a4<a9.length)){A.a(a9,a4)
q=1
break A}a5.w=a9[a4]
if(!(a4<f.length)){A.a(f,a4)
q=1
break A}a5.r=f[a4]
e=a3.e
e===$&&A.k()
if(!(a4<e.length)){A.a(e,a4)
q=1
break A}a5.x=e[a4]}case 1:return 0
case 2:return b0.c=o.at(-1),3}}}},
$ib1:1}
A.oT.prototype={
$1(a){return this.a.b=a},
$S:25}
A.oU.prototype={
$1(a){var s,r=this.b,q=B.c.I(a,60)
if(!(q>=0&&q<r.length))return A.a(r,q)
s=r[q]
q=B.c.B(a,60)
r=this.a.a.d
r===$&&A.k()
return new A.m(s,q*r.e)},
$S:76}
A.oV.prototype={
$1(a){var s,r=this.a
if(!(a>=0&&a<r.length))return A.a(r,a)
r=r[a]
s=$.x9()
return s.b.test(r.a)},
$S:7}
A.uC.prototype={
$2(a,b){var s,r,q=this.a
for(;;){if(!(a>=0&&a<q.length))break
A:{if(!(a>=0&&a<q.length))return A.a(q,a)
s=A.a7(q[a])
r=$.CE()
if(r.b.test(s))break A
q=$.Cx()
return q.b.test(s)}a+=b}return!1},
$S:42}
A.kF.prototype={
ao(a){return new A.M(this.pV(a),t.Y)},
pV(a){var s=this
return function(){var r=a
var q=0,p=2,o=[],n,m,l,k,j,i,h,g,f,e,d,c,b,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4
return function $async$ao(b5,b6,b7){if(b6===1){o.push(b7)
q=p}for(;;)A:switch(q){case 0:b1=r.a
b2=b1.length
b3=s.a
b4=b3.a
b4===$&&A.k()
n=b2*b4
m=new Float32Array(n)
l=new Int32Array(b2)
k=s.d,j=t.m,i=s.c,h=0
case 3:g=Math.min(h+i,b2)
f=s.lH(b1,h,g)
e=A.lr()
d=b3.bq(f.a),c=d.$ti,d=new A.W(d.a(),c.h("W<1>")),c=c.c
case 6:if(!d.k()){q=7
break}b=d.b
if(b==null)b=c.a(b)
q=8
return b5.b=null,1
case 8:if(b!=null)e.b=b
q=6
break
case 7:for(d=A.Z(f.b,0,j),c=J.x(d.a),b=d.b,d=new A.y(c,b,A.j(d).h("y<1>"));d.k();){a0=d.c
a0=a0>=0?new A.m(b+a0,c.gn()):A.l(A.E())
a1=a0.b
a2=a1.a
a3=a1.b
for(a0=a0.a*b4,a4=a2;a4<=a3;++a4){if(!(a4>=0&&a4<b2)){A.a(l,a4)
q=1
break A}l[a4]=l[a4]+1
for(a5=a4*b4,a6=0;a6<b4;++a6){a7=a5+a6
if(!(a7>=0&&a7<n)){A.a(m,a7)
q=1
break A}a8=m[a7]
a9=e.b
if(a9===e)A.l(A.jX(""))
m[a7]=a8+J.al(a9,a0+a6)}}}if(g===b2){q=5
break}case 4:h+=k
q=3
break
case 5:for(b3=A.Z(l,0,t.S),k=J.x(b3.a),j=b3.b,b3=new A.y(k,j,A.j(b3).h("y<1>"));b3.k();){i=b3.c
i=i>=0?new A.m(j+i,k.gn()):A.l(A.E())
a4=i.a
b0=i.b
a6=a4*b4
i=b0>1
d=(a4+1)*b4
for(;;){if(!(i&&a6<d))break
if(!(a6>=0&&a6<n)){A.a(m,a6)
q=1
break A}m[a6]=m[a6]/b0;++a6}}r.c=m
case 1:return 0
case 2:return b5.c=o.at(-1),3}}}},
lH(a4,a5,a6){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3
t.u.a(a4)
s=new A.as("")
r=t.t
q=A.d([],r)
for(p=this.b,o=t.S,n=a5;n<a6;++n){if(!(n>=0&&n<a4.length))return A.a(a4,n)
m=p.fq(a4[n].a)
s.a+=m
B.a.F(q,A.zj(m.length,new A.qf(n),o))
if(!(n<a4.length))return A.a(a4,n)
if(a4[n].b){s.a+=" "
B.a.j(q,n)}}l=A.d([p.b],r)
k=A.d([B.bi],t.hC)
for(r=s.p(0),r=p.x.am(0,r),r=new A.b_(r.a,r.b,r.c),o=p.a,j=p.d,i=t.F;r.k();){h=r.d
g=(h==null?i.a(h):h).b
f=g.index
if(0>=g.length)return A.a(g,0)
e=g[0]
e.toString
e=p.fv(e)
d=e.length
c=f
b=0
for(;b<e.length;e.length===d||(0,A.o)(e),++b,c=a0){a=e[b]
if(a===j)a0=f+g[0].length
else{a1=o.i(0,a)
a2=c===f?0:2
a0=c+a1.length-a2}B.a.j(l,a)
a1=q.length
if(!(c>=0&&c<a1))return A.a(q,c)
c=q[c]
a2=a0-1
if(!(a2>=0&&a2<a1))return A.a(q,a2)
B.a.j(k,new A.m(c,q[a2]))}}B.a.j(l,p.c)
B.a.j(k,B.bi)
r=l.length
p=this.a.e
p===$&&A.k()
a3=Math.min(r,p.d)
return new A.m(B.a.a8(l,0,a3),B.a.a8(k,0,a3))},
$ib1:1}
A.qf.prototype={
$1(a){A.q(a)
return this.a},
$S:2}
A.i_.prototype={
pI(a){var s,r,q,p,o,n,m,l,k=this
if(a.length===0)return B.G
s=k.f+a+k.r
r=A.T(new A.aI(s),t.V.h("i.E"))
q=A.d([],t.t)
p=new A.qr(k,q)
p.$1(s)
for(o=k.b,n=k.c;o<=n;++o)for(m=0;l=m+o,l<=r.length;++m)p.$1(A.bv(r,m,l))
return q},
fU(a,b,c){var s,r,q,p,o,n,m,l,k,j=this,i=j.pI(a),h=i.length
if(h===0)return
s=j.z
s===$&&A.k()
r=new Float64Array(s)
for(q=0;p=i.length,q<p;i.length===h||(0,A.o)(i),++q){o=i[q]
p=j.x
p===$&&A.k()
n=p+o*s*4
for(m=0;m<s;++m){p=r[m]
l=j.w
l===$&&A.k()
l=l.getFloat32(n,!0)
if(!(m<s))return A.a(r,m)
r[m]=p+l
n+=4}}for(h=b.$flags|0,m=0;m<s;++m){l=c+m
k=r[m]
h&2&&A.f(b)
if(!(l<b.length))return A.a(b,l)
b[l]=k/p}}}
A.qr.prototype={
$1(a){var s,r=this.a,q=A.Jg(B.l.M(a),r.e)
q=A.aK(q,0,A.bQ(r.d,"count",t.S),A.J(q).c)
s=q.$ti
return B.a.F(this.b,new A.ai(q,s.h("b(S.E)").a(new A.qs(r)),s.h("ai<S.E,b>")))},
$S:30}
A.qs.prototype={
$1(a){var s
A.q(a)
s=this.a.y
s===$&&A.k()
return B.c.B(a,s)},
$S:2}
A.bf.prototype={}
A.na.prototype={}
A.qt.prototype={
kS(a,b){var s,r,q,p,o,n=this,m=n.a,l=A.J(m),k=l.h("h<b>(1)")
l=l.h("ai<1,h<b>>")
s=A.A1(new A.ai(m,k.a(new A.qu()),l))
r=A.A1(new A.ai(m,k.a(new A.qv()),l))
l=t.uw
k=A.d([],l)
for(q=m.length,p=0;p<m.length;m.length===q||(0,A.o)(m),++p)k.push(m[p].a)
q=A.d([],l)
for(o=m.length,p=0;p<m.length;m.length===o||(0,A.o)(m),++p)q.push(m[p].b)
k=A.Ab(k,q,s,r)
n.c!==$&&A.G()
n.c=k
k=A.d([],l)
for(q=m.length,p=0;p<m.length;m.length===q||(0,A.o)(m),++p)k.push(m[p].b)
l=A.d([],l)
for(q=m.length,p=0;p<m.length;m.length===q||(0,A.o)(m),++p)l.push(m[p].a)
m=A.Ab(k,l,r,s)
n.d!==$&&A.G()
n.d=m},
fH(){return new A.M(this.pY(),t.g)},
pY(){var s=this
return function(){var r=0,q=1,p=[],o,n,m,l,k,j,i,h,g,f
return function $async$fH(a,b,c){if(b===1){p.push(c)
r=q}for(;;)switch(r){case 0:h=s.b
g=s.a
f=(5+h*4)*g.length
h=5+h,o=0,n=0
case 2:if(!(n<h)){r=4
break}m=n>=5
l=0
case 5:if(!(l<g.length)){r=7
break}k=g[l]
o+=m?4:1
if(J.cV(k.a)||J.cV(k.b)){r=6
break}j=s.c
j===$&&A.k()
j.e1(l,m)
i=s.d
i===$&&A.k()
i.e1(l,m)
j.iN(l,i.at)
i.iN(l,j.at)
r=B.c.B(l,64)===0?8:9
break
case 8:r=10
return a.b=o/f,1
case 10:case 9:case 6:++l
r=5
break
case 7:j=s.c
j===$&&A.k()
j.jo()
j=s.d
j===$&&A.k()
j.jo()
case 3:++n
r=2
break
case 4:return 0
case 1:return a.c=p.at(-1),3}}}},
jj(a){var s,r,q,p,o,n,m,l,k,j,i,h,g,f=this.a
if(!(a>=0&&a<f.length))return A.a(f,a)
s=f[a]
r=s.a
q=s.b
f=J.X(r)
if(f.gW(r)||J.cV(q))return B.dY
p=this.c
p===$&&A.k()
p.e1(a,!0)
o=this.d
o===$&&A.k()
o.e1(a,!0)
n=A.d([],t.yf)
for(m=J.X(q),l=0;l<m.gl(q);++l)for(k=0;k<f.gl(r);++k){j=p.at
i=l*f.gl(r)+k
if(!(i>=0&&i<j.length))return A.a(j,i)
i=j[i]
j=o.at
h=k*m.gl(q)+l
if(!(h>=0&&h<j.length))return A.a(j,h)
g=Math.sqrt(i*j[h])
if(g>=0.3)B.a.j(n,new A.iN(g,k,l))}B.a.ah(n,new A.qw())
return n}}
A.qu.prototype={
$1(a){return t.bA.a(a).a},
$S:71}
A.qv.prototype={
$1(a){return t.bA.a(a).b},
$S:71}
A.qw.prototype={
$2(a,b){var s=t.iq
s.a(a)
return B.m.aj(s.a(b).a,a.a)},
$S:78}
A.t1.prototype={
kW(a,b,c,d){var s,r,q,p,o,n,m,l,k,j,i,h,g,f=this
f.mG(c)
s=f.f
s===$&&A.k()
r=new Float64Array(s)
q=f.c
B.H.R(r,0,s,1/q)
f.w!==$&&A.G()
f.w=r
s=new Float64Array(s)
f.x!==$&&A.G()
f.x=s
for(s=f.b,r=s.length,p=f.y,o=p.length,n=p.$flags|0,m=0;m<s.length;s.length===r||(0,A.o)(s),++m)for(l=J.x(s[m]);l.k();){k=l.gn()
if(k>>>0!==k||k>=o)return A.a(p,k)
j=p[k]
n&2&&A.f(p)
p[k]=j+1}i=B.H.ap(p,0,new A.t2(),t.i)
for(h=0;h<q;++h){if(!(h<o))return A.a(p,h)
s=p[h]
r=Math.max(i,1)
n&2&&A.f(p)
p[h]=s/r}for(s=f.Q,r=s.$flags|0,g=-60;g<=60;++g){r&2&&A.f(s)
s[g+60]=1/(1+Math.abs(g-1))}},
mG(b2){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8=this,a9=a8.a,b0=a9.length,b1=new Float64Array(b0)
a8.e!==$&&A.G()
a8.e=b1
s=b2+1
r=new Int32Array(s)
for(q=a8.b,p=0,o=0;o<a9.length;++o){if(!(o<b0))return A.a(b1,o)
b1[o]=p
n=J.L(a9[o])
if(!(o<q.length))return A.a(q,o)
p+=n*J.L(q[o])
if(!(o<a9.length))return A.a(a9,o)
n=J.x(a9[o])
while(n.k()){m=n.gn()+1
if(!(m>=0&&m<s))return A.a(r,m)
l=r[m]
if(!(m<s))return A.a(r,m)
r[m]=l+1}}for(k=0;k<b2;k=j){j=k+1
n=r[j]
m=r[k]
if(!(j<s))return A.a(r,j)
r[j]=n+m}i=new Int32Array(A.ak(r))
if(!(b2>=0))return A.a(r,b2)
n=r[b2]
h=new Int32Array(n)
g=new Int32Array(n)
for(m=i.length,o=0;o<a9.length;++o){f=0
for(;;){if(!(o<a9.length))return A.a(a9,o)
if(!(f<J.L(a9[o])))break
if(!(o<a9.length))return A.a(a9,o)
l=J.al(a9[o],f)
if(!(l>=0&&l<m))return A.a(i,l)
e=i[l]
i.$flags&2&&A.f(i)
i[l]=e+1
if(!(e>=0&&e<n))return A.a(h,e)
h[e]=o
if(!(e<n))return A.a(g,e)
g[e]=f;++f}}m=new Int32Array(p)
a8.d!==$&&A.G()
a8.d=m
l=new Int32Array(s)
a8.r!==$&&A.G()
a8.r=l
d=a8.c
c=new Int32Array(d)
B.C.R(c,0,d,-1)
b=new Int32Array(d)
for(a=0,k=0;k<b2;k=j){if(!(k<s))return A.a(l,k)
l[k]=a
for(e=r[k],j=k+1;e<r[j];++e){if(!(e>=0&&e<n))return A.a(h,e)
o=h[e]
if(!(o>=0&&o<q.length))return A.a(q,o)
a0=q[o]
if(!(o<a9.length))return A.a(a9,o)
a1=J.L(a9[o])
if(!(o<b0))return A.a(b1,o)
a2=B.m.dg(b1[o])
if(!(e<n))return A.a(g,e)
a3=a2+g[e]
for(a2=J.X(a0),a4=0;a4<a2.gl(a0);++a4,a3+=a1){a5=a2.i(a0,a4)
if(!(a5>=0&&a5<d))return A.a(c,a5)
if(c[a5]!==k){if(!(a5<d))return A.a(c,a5)
c[a5]=k
a6=a+1
if(!(a5<d))return A.a(b,a5)
b[a5]=a
a=a6}if(!(a5<d))return A.a(b,a5)
a7=b[a5]
if(!(a3>=0&&a3<p))return A.a(m,a3)
m[a3]=a7}}}a8.f!==$&&A.G()
a8.f=a
if(!(b2<s))return A.a(l,b2)
l[b2]=a},
e1(a,b){var s,r,q=this,p=q.a
if(!(a>=0&&a<p.length))return A.a(p,a)
s=J.L(p[a])
p=q.b
if(!(a<p.length))return A.a(p,a)
r=J.L(p[a])
p=s*r
if(q.at.length<p)q.at=new Float64Array(p*2)
if(q.ax.length<r)q.ax=new Float64Array(r*2)
if(b)q.lM(a,s,r)
else q.lN(a,s,r)},
lN(a0,a1,a2){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b=this,a=b.e
a===$&&A.k()
if(!(a0>=0&&a0<a.length))return A.a(a,a0)
s=B.m.dg(a[a0])
for(a=b.y,r=b.b,q=a.length,p=0;p<a2;++p){o=p*a1
if(!(a0<r.length))return A.a(r,a0)
n=J.al(r[a0],p)
if(!(n>=0&&n<q))return A.a(a,n)
m=a[n]*0.1
n=b.ax
n.$flags&2&&A.f(n)
if(!(p<n.length))return A.a(n,p)
n[p]=m
for(n=(p+0.5)/a2,l=s+o,k=0,j=0;j<a1;++j){i=Math.exp(-4*Math.abs((j+0.5)/a1-n))
k+=i
h=b.at
g=o+j
f=b.w
f===$&&A.k()
e=b.d
e===$&&A.k()
d=l+j
if(!(d>=0&&d<e.length))return A.a(e,d)
d=e[d]
if(!(d>=0&&d<f.length))return A.a(f,d)
d=f[d]
h.$flags&2&&A.f(h)
if(!(g>=0&&g<h.length))return A.a(h,g)
h[g]=i*d}c=0.9/k
for(n=b.at,l=n.length,h=n.$flags|0,j=0;j<a1;++j){g=o+j
if(!(g>=0&&g<l))return A.a(n,g)
f=n[g]*c
h&2&&A.f(n)
n[g]=f
m+=f}for(j=0;j<a1;++j){g=o+j
if(!(g>=0&&g<l))return A.a(n,g)
f=n[g]
h&2&&A.f(n)
n[g]=f/m}n=b.ax
if(!(p<n.length))return A.a(n,p)
l=n[p]
n.$flags&2&&A.f(n)
n[p]=l/m}},
lM(c5,c6,c7){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8,b9,c0,c1,c2=this,c3=c2.ay,c4=c6*c7
if(c3.length<c4){c3=c4*2
s=c2.ay=new Float64Array(c3)
c2.ch=new Float64Array(c3)
c3=s}if(c2.db.length<c7)c2.db=new Float64Array(c7*2)
s=c2.CW
if(s.length<c6){s=c6*2
r=c2.CW=new Float64Array(s)
c2.cx=new Float64Array(s)
c2.cy=new Float64Array(s)
s=r}r=c2.e
r===$&&A.k()
if(!(c5>=0&&c5<r.length))return A.a(r,c5)
q=B.m.dg(r[c5])
r=c2.b
if(!(c5<r.length))return A.a(r,c5)
p=r[c5]
o=c2.Q
n=c2.ch
m=c2.cx
r=c2.w
r===$&&A.k()
for(l=s.$flags|0,k=0;k<c6;++k){for(j=0,i=0;i<c6;++i){h=i-k
if(h<-60)h=0
else h=h>60?120:h+60
j+=o[h]}l&2&&A.f(s)
if(!(k<s.length))return A.a(s,k)
s[k]=0.9/j}for(l=c3.length,h=n.length,g=r.length,f=m.length,e=c6<=60,d=s.length,c=c2.y,b=J.X(p),a=c.length,a0=0.9/c6,a1=c3.$flags|0,a2=n.$flags|0,a3=m.$flags|0,a4=0;a4<c7;++a4){a5=a4*c6
a6=b.i(p,a4)
if(!(a6>=0&&a6<a))return A.a(c,a6)
a7=c[a6]*0.1
j=0
if(a4===0)for(a6=c2.d,a8=a7/c6,k=0;k<c6;++k){a6===$&&A.k()
a9=q+k
if(!(a9>=0&&a9<a6.length))return A.a(a6,a9)
a9=a6[a9]
if(!(a9>=0&&a9<g))return A.a(r,a9)
a9=a0*r[a9]
a1&2&&A.f(c3)
if(!(k<l))return A.a(c3,k)
c3[k]=a9
a2&2&&A.f(n)
if(!(k<h))return A.a(n,k)
n[k]=a8
j=j+a9+a8}else{for(a6=a5-c6,k=0;k<c6;++k){a8=a6+k
if(!(a8>=0&&a8<l))return A.a(c3,a8)
a9=c3[a8]
if(!(a8<h))return A.a(n,a8)
b0=a9+n[a8]
a8=a5+k
a2&2&&A.f(n)
if(!(a8>=0&&a8<h))return A.a(n,a8)
n[a8]=b0*a7
if(!(k<d))return A.a(s,k)
a8=s[k]
a3&2&&A.f(m)
if(!(k<f))return A.a(m,k)
m[k]=b0*a8}for(a6=c2.d,a8=q+a5,i=0;i<c6;++i){b1=0
if(e)for(b2=i+60,k=0;k<c6;++k,--b2){if(!(k<f))return A.a(m,k)
a9=m[k]
if(!(b2>=0&&b2<121))return A.a(o,b2)
b1+=a9*o[b2]}else for(k=0;k<c6;++k){if(!(k<f))return A.a(m,k)
a9=m[k]
b3=i-k
if(b3<-60)b3=0
else b3=b3>60?120:b3+60
b1+=a9*o[b3]}a9=a5+i
a6===$&&A.k()
b3=a8+i
if(!(b3>=0&&b3<a6.length))return A.a(a6,b3)
b3=a6[b3]
if(!(b3>=0&&b3<g))return A.a(r,b3)
b3=b1*r[b3]
a1&2&&A.f(c3)
if(!(a9>=0&&a9<l))return A.a(c3,a9)
c3[a9]=b3
if(!(a9<h))return A.a(n,a9)
j=j+b3+n[a9]}}a6=c2.db
b4=1/j
a6.$flags&2&&A.f(a6)
if(!(a4<a6.length))return A.a(a6,a4)
a6[a4]=b4
for(k=0;k<c6;++k){a6=a5+k
if(!(a6>=0&&a6<l))return A.a(c3,a6)
a8=c3[a6]
a1&2&&A.f(c3)
c3[a6]=a8*b4
if(!(a6<h))return A.a(n,a6)
a8=n[a6]
a2&2&&A.f(n)
n[a6]=a8*b4}}a0=c2.dx
b5=a0<3e6
if(b5)c2.dx=a0+c4
b6=c2.cy
for(k=0;k<c6;++k){a3&2&&A.f(m)
if(!(k<f))return A.a(m,k)
m[k]=1}for(a4=c7-1,c4=b6.length,a0=c2.as,a1=a0.$flags|0,a2=b6.$flags|0;a4>=0;--a4){a5=a4*c6
for(a6=c2.at,a8=a6.$flags|0,j=0,k=0;k<c6;++k){a9=a5+k
if(!(a9>=0&&a9<l))return A.a(c3,a9)
b3=c3[a9]
if(!(k<f))return A.a(m,k)
b3*=m[k]
a8&2&&A.f(a6)
if(!(a9<a6.length))return A.a(a6,a9)
a6[a9]=b3
if(!(a9<h))return A.a(n,a9)
j=j+b3+n[a9]*m[k]}for(a9=a6.length,b7=0,k=0;k<c6;++k){b3=a5+k
if(!(b3>=0&&b3<a9))return A.a(a6,b3)
b8=a6[b3]/j
a8&2&&A.f(a6)
a6[b3]=b8
b7+=b8}a6=c2.ax
a8=Math.max(0,1-b7)
a6.$flags&2&&A.f(a6)
if(!(a4<a6.length))return A.a(a6,a4)
a6[a4]=a8
if(a4===0)break
a6=b.i(p,a4)
if(!(a6>=0&&a6<a))return A.a(c,a6)
a7=c[a6]*0.1
for(a6=c2.d,a8=q+a5,i=0;i<c6;++i){a6===$&&A.k()
a9=a8+i
if(!(a9>=0&&a9<a6.length))return A.a(a6,a9)
a9=a6[a9]
if(!(a9>=0&&a9<g))return A.a(r,a9)
a9=r[a9]
if(!(i<f))return A.a(m,i)
b3=m[i]
a2&2&&A.f(b6)
if(!(i<c4))return A.a(b6,i)
b6[i]=a9*b3}a6=c2.db
if(!(a4<a6.length))return A.a(a6,a4)
b9=a6[a4]/j
for(a6=a5-c6,c0=0,k=0;k<c6;++k){if(b5){a8=a6+k
if(!(a8>=0&&a8<l))return A.a(c3,a8)
a9=c3[a8]
if(!(a8<h))return A.a(n,a8)
a8=n[a8]
if(!(k<d))return A.a(s,k)
b0=(a9+a8)*s[k]*b9}else b0=0
for(b1=0,i=0;i<c6;++i){a8=i-k
if(e)b2=a8+60
else if(a8<-60)b2=0
else{a8=a8>60?120:a8+60
b2=a8}if(!(b2>=0&&b2<121))return A.a(o,b2)
a8=o[b2]
if(!(i<c4))return A.a(b6,i)
c1=a8*b6[i]
b1+=c1
if(b5){a8=a0[b2]
a1&2&&A.f(a0)
a0[b2]=a8+c1*b0}}if(!(k<d))return A.a(s,k)
a8=s[k]
if(!(k<f))return A.a(m,k)
a8=b1*a8+a7*m[k]
a3&2&&A.f(m)
m[k]=a8
c0+=a8}for(a6=c6/c0,k=0;k<c6;++k){if(!(k<f))return A.a(m,k)
a8=m[k]
a3&2&&A.f(m)
m[k]=a8*a6}}},
iN(a2,a3){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0=this,a1=a0.a
if(!(a2<a1.length))return A.a(a1,a2)
s=J.L(a1[a2])
a1=a0.b
if(!(a2<a1.length))return A.a(a1,a2)
r=J.L(a1[a2])
q=a0.e
q===$&&A.k()
if(!(a2<q.length))return A.a(q,a2)
p=B.m.dg(q[a2])
for(q=a0.z,o=q.length,n=q.$flags|0,m=a3.length,l=0;l<r;++l){k=l*s
for(j=a0.x,i=a0.d,h=p+k,g=a0.at,f=g.length,e=0;e<s;++e){j===$&&A.k()
i===$&&A.k()
d=h+e
if(!(d>=0&&d<i.length))return A.a(i,d)
d=i[d]
if(!(d>=0&&d<j.length))return A.a(j,d)
c=j[d]
b=k+e
if(!(b>=0&&b<f))return A.a(g,b)
b=g[b]
a=e*r+l
if(!(a>=0&&a<m))return A.a(a3,a)
a=a3[a]
j.$flags&2&&A.f(j)
j[d]=c+b*a}if(!(a2<a1.length))return A.a(a1,a2)
j=J.al(a1[a2],l)
if(!(j>=0&&j<o))return A.a(q,j)
i=q[j]
h=a0.ax
if(!(l<h.length))return A.a(h,l)
h=h[l]
n&2&&A.f(q)
q[j]=i+h}},
jo(){var s,r,q,p,o,n,m,l,k,j,i,h=this,g=h.r,f=h.w,e=h.x,d=0
for(;;){s=d+1
g===$&&A.k()
r=g.length
if(!(s<r))break
if(!(d<r))return A.a(g,d)
q=g[d]
p=g[s]
for(o=q,n=0;o<p;++o){e===$&&A.k()
if(!(o>=0&&o<e.length))return A.a(e,o)
n+=e[o]+0.01}for(o=q;o<p;++o){f===$&&A.k()
e===$&&A.k()
if(!(o>=0&&o<e.length))return A.a(e,o)
r=e[o]
f.$flags&2&&A.f(f)
if(!(o<f.length))return A.a(f,o)
f[o]=(r+0.01)/n
e.$flags&2&&A.f(e)
e[o]=0}d=s}for(g=h.c,f=h.z,e=f.length,n=0,d=0;d<g;++d){if(!(d<e))return A.a(f,d)
n+=f[d]+0.01}for(r=h.y,m=r.$flags|0,l=f.$flags|0,d=0;d<g;++d){if(!(d<e))return A.a(f,d)
k=f[d]
m&2&&A.f(r)
if(!(d<r.length))return A.a(r,d)
r[d]=(k+0.01)/n
l&2&&A.f(f)
f[d]=0}if(h.dx>0){g=h.as
j=B.H.ap(g,0,new A.t3(),t.i)+1e-9
for(f=h.Q,e=f.$flags|0,r=g.$flags|0,i=0;i<121;++i){m=g[i]
e&2&&A.f(f)
f[i]=m/j+0.00001
r&2&&A.f(g)
g[i]=0}h.dx=0}}}
A.t2.prototype={
$2(a,b){return A.bm(a)+A.bm(b)},
$S:68}
A.t3.prototype={
$2(a,b){return A.bm(a)+A.bm(b)},
$S:68}
A.pM.prototype={
kP(a,b,c){var s,r,q,p=this,o=p.a,n=t.y2,m=A.d([o],n)
for(s=c.length,r=0;r<c.length;c.length===s||(0,A.o)(c),++r)m.push(c[r].a)
m=B.a.bk(m,A.BU())
p.d!==$&&A.G()
p.d=m
m=p.b
p.h8(o,m,!1)
if(B.a.bk(p.w,new A.pP()))throw A.e(A.O('"'+o.a.a+'" and "'+m.a.a+'" have no passages in common',null,null))
for(m=c.length,r=0;r<c.length;c.length===m||(0,A.o)(c),++r){q=c[r]
p.h8(q.a,q.b,!0)}o=A.d([o],n)
for(n=c.length,r=0;r<c.length;c.length===n||(0,A.o)(c),++r)o.push(c[r].a)
n=o.length
r=0
for(;r<o.length;o.length===n||(0,A.o)(o),++r)p.l5(o[r])},
gmH(){return B.a.bk(A.d([this.a,this.b],t.y2),new A.pO())},
h8(a,b,a0){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d=this,c=d.d
c===$&&A.k()
s=A.qy(a,d.e,c)
r=A.qy(b,d.f,!1)
for(c=d.r,q=t.t,p=!a0,o=d.w,n=0;n<b.gaU().a.length-1;){m=A.d([],q)
for(l=A.v3(b,n,a),k=l.length,j=0;j<l.length;l.length===k||(0,A.o)(l),++j){i=l[j]
h=a.gaz()
g=h.length
if(!(i>=0&&i<g))return A.a(h,i)
f=h[i]
e=i+1
for(;;){if(!(e<g))return A.a(h,e)
if(!(f<h[e]))break
m.push(s.i(0,f));++f}}if(p)B.a.j(o,new A.m(n,m.length))
l=A.d([],q)
k=b.gaz()
h=k.length
if(!(n<h))return A.a(k,n)
f=k[n];++n
for(;;){if(!(n<h))return A.a(k,n)
if(!(f<k[n]))break
l.push(r.i(0,f));++f}B.a.j(c,new A.dV(m,l))}},
l5(a0){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b=this,a=a0.a1("gloss")
if(a==null||b.b.a.e!=="en")return
s=b.d
s===$&&A.k()
r=A.qy(a0,b.e,s)
q=A.aR(t.m)
for(s=a0.b,p=b.f,o=t.F,n=b.r,m=t.t,l=a.b,k=a.c,j=k.length,i=0;i<s;++i){h=r.i(0,i)
if(!(i<j))return A.a(k,i)
if(!q.j(0,new A.m(h,k[i])))continue
h=$.eS()
g=l.i(0,k[i])
f=h.am(0,A.Y(g,"."," "))
if(!f.gu(0).k())continue
h=A.d([r.i(0,i)],m)
g=A.d([],m)
for(e=new A.b_(f.a,f.b,f.c);e.k();){d=e.d
c=(d==null?o.a(d):d).b
if(0>=c.length)return A.a(c,0)
c=c[0]
c.toString
g.push(p.aY(A.BT(A.dv(c,"en"),"en"),new A.pN(b)))}B.a.j(n,new A.dV(h,g))}},
bU(){return new A.M(this.pS(),t.g)},
pS(){var s=this
return function(){var r=0,q=2,p=[],o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6
return function $async$bU(b7,b8,b9){if(b8===1){p.push(b9)
r=q}for(;;)A:switch(r){case 0:b6=A.A0(s.r,4)
o=b6.fH(),n=o.$ti,o=new A.W(o.a(),n.h("W<1>")),n=n.c
case 3:if(!o.k()){r=4
break}m=o.b
r=5
return b7.b=(m==null?n.a(m):m)*0.92,1
case 5:r=3
break
case 4:o=s.b
l=A.Ig(o)
k=A.af(o.b,"",!1,t.N)
n=s.w,m=A.Z(n,0,t.m),j=J.x(m.a),i=m.b,m=new A.y(j,i,A.j(m).h("y<1>")),h=t.s,g=t.L,f=t.AI,e=t.S,d=t.jO,c=s.a
case 6:if(!m.k()){r=7
break}b=m.c
b=b>=0?new A.m(i+b,j.gn()):A.l(A.E())
a=b.a
a0=b.b.a
b=o.gaz()
a1=b.length
if(!(a0>=0&&a0<a1)){A.a(b,a0)
r=1
break}a2=b[a0]
a3=a0+1
if(!(a3<a1)){A.a(b,a3)
r=1
break}a4=b[a3]-a2
if(a4<0)A.l(A.aY("Length must be a non-negative integer: "+a4,null))
a5=A.d(new Array(a4),d)
for(a6=0;a6<a4;++a6)a5[a6]=A.d([],f)
a7=s.gmH()?A.Jb(c,o,a0):null
b=A.aR(e)
a1=a7==null
if(a1)a3=null
else{a3=A.J(a7)
a3=new A.ee(a7,a3.h("i<b>(1)").a(new A.pQ()),a3.h("ee<1,b>"))}if(a3!=null)b.F(0,a3)
a3=A.Z(a1?B.e3:a7,0,g)
a8=J.x(a3.a)
a9=a3.b
a3=new A.y(a8,a9,A.j(a3).h("y<1>"))
while(a3.k()){b0=a3.c
b0=b0>=0?new A.m(a9+b0,a8.gn()):A.l(A.E())
b1=b0.a
if(!(b1>=0&&b1<a5.length)){A.a(a5,b1)
r=1
break A}b2=a5[b1]
b3=A.d([],f)
for(b0=J.x(b0.b);b0.k();)b3.push(new A.m(b0.gn()+1,!0))
B.a.F(b2,b3)}for(a3=b6.jj(a),a8=a3.length,a1=!a1,b4=0;b4<a3.length;a3.length===a8||(0,A.o)(a3),++b4){b5=a3[b4]
if(a1){a9=b5.c
if(!(a9>=0&&a9<a7.length)){A.a(a7,a9)
r=1
break A}a9=a7[a9].length!==0||b.q(0,b5.b)}else a9=!1
if(a9)continue
a9=b5.c
if(!(a9>=0&&a9<a5.length)){A.a(a5,a9)
r=1
break A}B.a.j(a5[a9],new A.m(b5.b+1,b5.a>=0.5))}A.I8(o,a2,a5,l)
for(b1=0;b1<a4;++b1){if(!(b1<a5.length)){A.a(a5,b1)
r=1
break A}B.a.ah(a5[b1],new A.pR())
b=A.d([],h)
if(!(b1<a5.length)){A.a(a5,b1)
r=1
break A}a1=a5[b1]
a3=a1.length
b4=0
for(;b4<a1.length;a1.length===a3||(0,A.o)(a1),++b4){a8=a1[b4]
a9=""+a8.a
b.push(a8.b?a9:a9+"?")}B.a.m(k,a2+b1,B.a.T(b," "))}r=B.c.B(a,64)===0?8:9
break
case 8:r=10
return b7.b=0.92+0.08*a/n.length,1
case 10:case 9:r=6
break
case 7:t.a.a(k)
s.c!==$&&A.G()
s.c=k
case 1:return 0
case 2:return b7.c=p.at(-1),3}}}}}
A.pP.prototype={
$1(a){return t.m.a(a).b===0},
$S:80}
A.pO.prototype={
$1(a){var s=t.AW.a(a).c
return s.q(s,"strong")},
$S:67}
A.pN.prototype={
$0(){return this.a.f.a},
$S:4}
A.pQ.prototype={
$1(a){return t.L.a(a)},
$S:66}
A.pR.prototype={
$2(a,b){var s=t.dM
return B.c.aj(s.a(a).a,s.a(b).a)},
$S:83}
A.k2.prototype={
kB(a,b){var s,r,q,p=this
for(s=b.$ti,r=new A.Q(b,b.gl(0),s.h("Q<S.E>")),s=s.h("S.E");r.k();){q=r.d
if(q==null)q=s.a(q)
if(q.a.y==="forms")p.mo(q)
else p.mp(q)}p.b.a_(0,p.gmm())},
eU(a){var s=A.e2(a.toLowerCase()),r=A.J(s)
return A.Bk(A.bv(new A.ai(s,r.h("b(1)").a(new A.o3()),r.h("ai<1,b>")),0,null))},
hT(a,b,c,d){var s=this,r=s.a,q=A.wZ(A.dv(c,r),r)
if(a.length===0||q.length===0)return
r=s.d
if(r.i(0,q)==null)r.m(0,q,c)
r=new A.o2(q,d)
r.$2(s.b,a)
if(b!==a)r.$2(s.c,b)},
mp(a){var s,r,q,p,o,n,m,l,k,j,i,h,g=a.a1("lemma")
if(g==null)return
s=a.a1("text")
r=A.w(t.m,t.S)
for(q=a.b,p=s.c,o=p.length,n=g.c,m=n.length,l=0;l<q;++l){if(!(l<o))return A.a(p,l)
k=p[l]
if(!(l<m))return A.a(n,l)
r.bW(new A.m(k,n[l]),new A.o0(),new A.o1())}for(q=new A.aG(r,r.$ti.h("aG<1,2>")).gu(0),p=s.b,o=this.a,n=g.b;q.k();){m=q.d
j=m.a
i=m.b
h=p.i(0,j.a)
this.hT(A.wZ(A.dv(h,o),o),this.eU(h),n.i(0,j.b),i)}},
mo(a){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b=a.a1("text")
b.toString
s=a.a1("form")
s.toString
r=a.a1("n")
for(q=r.b,p=r.c,o=p.length,n=s.b,s=s.c,m=s.length,l=this.a,k=b.b,b=b.c,j=b.length,i=0;h=a.gaU(),i<h.a.length-1;){h=h.i(0,i)
g=A.t("~\\d+$",!0,!1,!1)
f=A.fX(h,g,"",0)
h=a.gaz()
g=h.length
if(!(i<g))return A.a(h,i)
e=h[i];++i
for(;;){if(!(i<g))return A.a(h,i)
if(!(e<h[i]))break
if(!(e<o))return A.a(p,e)
d=A.Ix(q.i(0,p[e]))
if(!(e<m))return A.a(s,e)
c=A.wZ(n.i(0,s[e]),l)
if(!(e<j))return A.a(b,e)
this.hT(c,this.eU(k.i(0,b[e])),f,d);++e}}},
mn(a,b){var s,r,q,p,o,n,m,l,k,j,i,h
A.n(a)
for(s=t.gG.a(b).gae(),s=s.gu(s),r=this.e,q=a.length,p=t.jr,o=t.S;s.k();){n=s.gn()
m=n.length
l=0
for(;;){k=!1
if(l<q)if(l<m){if(!(l<q))return A.a(a,l)
k=a[l]===n[l]}if(!k)break;++l}if(l<2)continue
m=q-l
j=new A.m(m,B.b.L(n,l))
i=Math.max(1,m)
for(;;){if(!(i<=9&&i<q))break
n=B.b.L(a,q-i)
h=r.i(0,n)
if(h==null){h=A.w(p,o)
r.m(0,n,h)}n=h.i(0,j)
h.m(0,j,(n==null?0:n)+1);++i}}},
nu(a){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d=$.C7().i(0,A.mz(this.a))
if(d==null)return null
for(s=t.s,r=A.d([""],s),B.a.F(r,d.a),q=r.length,p=d.b,o=this.b,n=a.length,m=0;m<r.length;r.length===q||(0,A.o)(r),++m){l=r[m]
if(!B.b.aD(a,l)||n-l.length<2)continue
k=B.b.v(a,0,n-l.length)
for(j=A.d([""],s),B.a.F(j,p),i=j.length,h=k.length,g=0;g<j.length;j.length===i||(0,A.o)(j),++g){f=j[g]
if(!B.b.J(k,f)||h-f.length<2)continue
e=o.i(0,B.b.L(k,f.length))
if(e!=null)return e}}return null},
lW(a){var s,r,q,p,o,n,m,l,k,j
for(s=t.S,r=this.e,q=a.length,p=q-1,o=9;o>=2;--o){if(o>=p)continue
n=r.i(0,B.b.L(a,q-o))
if(n==null)continue
m=A.j(n)
l=new A.cs(n,m.h("cs<2>")).ap(0,0,new A.o_(),s)
if(l<4)continue
s=A.w(t.N,t.i)
for(r=new A.d8(n,n.r,n.e,m.h("d8<1,2>"));r.k();){p=r.d
k=p.a
j=p.b
if(j*10>=l)s.m(0,B.b.v(a,0,q-k.a)+k.b,j/l)}return s}return null},
ao(a){var s,r,q,p,o,n,m,l,k,j,i,h,g,f=this,e=a.a1("text")
e.toString
s=A.d([],t.xC)
for(r=e.b,q=r.a.length-1,p=f.a,o=f.c,n=f.b,m=0;m<q;++m){l=A.wZ(A.dv(r.i(0,m),p),p)
if(l.length!==0){k=o.i(0,f.eU(r.i(0,m)))
if(k==null)k=n.i(0,l)
if(k==null)k=f.nu(l)
s.push(k==null?f.lW(l):k)}else s.push(null)}j=new A.o4(f)
r=t.s
q=A.d([],r)
for(p=s.length,i=0;i<s.length;s.length===p||(0,A.o)(s),++i){h=s[i]
q.push(h==null?"":j.$1(h))}s=A.d([],r)
for(r=a.b,e=e.c,p=e.length,g=0;g<r;++g){if(!(g<p))return A.a(e,g)
o=e[g]
if(!(o<q.length))return A.a(q,o)
s.push(q[o])}return s}}
A.o3.prototype={
$1(a){A.q(a)
return a===768?769:a},
$S:2}
A.o2.prototype={
$2(a,b){var s,r,q
t.yZ.a(a)
s=a.i(0,b)
if(s==null){s=A.w(t.N,t.i)
a.m(0,b,s)}r=this.a
q=s.i(0,r)
if(q==null)q=0
s.m(0,r,q+this.b)},
$S:85}
A.o0.prototype={
$1(a){return A.q(a)+1},
$S:2}
A.o1.prototype={
$0(){return 1},
$S:4}
A.o_.prototype={
$2(a,b){return A.q(a)+A.q(b)},
$S:9}
A.o4.prototype={
$1(a){var s=t.gG.a(a).gar().bF(0,new A.o5()).a,r=this.a.d.i(0,s)
return r==null?s:r},
$S:87}
A.o5.prototype={
$2(a,b){var s=t.km
s.a(a)
s.a(b)
return b.b>a.b?b:a},
$S:88}
A.ha.prototype={
b4(){return"Distribution."+this.b}}
A.ba.prototype={}
A.o9.prototype={
$1(a){return t.hB.a(a).a.toLowerCase()===this.a.toLowerCase()},
$S:89}
A.oa.prototype={
$0(){return A.l(A.O('Unreviewed licence "'+this.a+'". Known: '+B.a.aX(B.aS,new A.o8(),t.N).T(0,", "),null,null))},
$S:51}
A.o8.prototype={
$1(a){return t.hB.a(a).a},
$S:90}
A.wx.prototype={
$0(){return A.d([],t.t)},
$S:91}
A.ww.prototype={
$2(a,b){var s,r=$.CO(),q=this.a,p=b-1,o=q.c
if(!(p>=0&&p<o.length))return A.a(o,p)
p=q.b.i(0,o[p])
if(r.b.test(p))return!0
for(r=this.b.c,q=r.length,s=a;s<b;++s){if(!(s<q))return A.a(r,s)
p=r[s]
if(!(b<q))return A.a(r,b)
if(p===r[b])return!0}return!1},
$S:42}
A.wy.prototype={
$0(){return A.d([],t.ne)},
$S:92}
A.vw.prototype={
$0(){var s,r,q,p=this.a.a1("form")
p.toString
s=A.d([],t.t)
for(r=p.b.a.length-1,q=0;q<r;++q)s.push(q)
B.a.ah(s,new A.vv(p))
p=t.S
return A.aK(s,0,A.bQ(100,"count",p),p).cb(0)},
$S:61}
A.vv.prototype={
$2(a,b){var s,r,q
A.q(a)
A.q(b)
s=this.a.d
r=s.length
if(!(b>=0&&b<r))return A.a(s,b)
q=s[b]
if(!(a>=0&&a<r))return A.a(s,a)
return B.c.aj(q,s[a])},
$S:9}
A.vM.prototype={
$2(a,b){var s,r,q,p,o,n,m,l,k,j,i
for(s=0,r=0,q=0,p=0;o=a.gaU().a.length-1,p<o;++p){n=A.v3(a,p,b)
if(n.length===0)continue;++s
o=a.gaz()
m=p+1
l=o.length
if(!(m<l))return A.a(o,m)
m=o[m]
if(!(p<l))return A.a(o,p)
r+=m-o[p]
for(o=n.length,k=0;k<n.length;n.length===o||(0,A.o)(n),++k){j=n[k]
m=b.gaz()
l=j+1
i=m.length
if(!(l>=0&&l<i))return A.a(m,l)
l=m[l]
if(!(j>=0&&j<i))return A.a(m,j)
q+=l-m[j]}}return s*2>=o&&q*3>r&&r*3>q},
$S:94}
A.pY.prototype={
kQ(a6,a7,a8){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3=this,a4=a3.a,a5=A.d([a4],t.y2)
for(s=a8.length,r=0;r<a8.length;a8.length===s||(0,A.o)(a8),++r)a5.push(a8[r].a)
q=B.a.bk(a5,A.BU())
a5=a3.e
s=t.L
a4=s.a(A.q8(a4,a5,q))
a3.r!==$&&A.G()
a3.r=a4
a4=a3.f
s=s.a(A.q8(a3.b,a4,!1))
a3.w!==$&&A.G()
a3.w=s
for(p=a8.length,o=a3.y,n=t.t,r=0;r<a8.length;a8.length===p||(0,A.o)(a8),++r){m=a8[r]
l=m.a
k=A.q8(l,a5,q)
j=m.b
i=A.q8(j,a4,!1)
for(h=0;h<j.gaU().a.length-1;){g=A.d([],n)
for(f=A.v3(j,h,l),e=f.length,d=0;d<f.length;f.length===e||(0,A.o)(f),++d){c=f[d]
b=l.gaz()
a=b.length
if(!(c>=0&&c<a))return A.a(b,c)
a0=b[c]
a1=c+1
if(!(a1<a))return A.a(b,a1)
B.a.F(g,B.a.a8(k,a0,b[a1]))}f=j.gaz()
e=f.length
if(!(h<e))return A.a(f,h)
b=f[h];++h
if(!(h<e))return A.a(f,h)
B.a.j(o,new A.dV(g,B.a.a8(i,b,f[h])))}}a4=a4.a
a5=new Int32Array(a4)
a3.x!==$&&A.G()
a3.x=a5
for(p=s.length,r=0;r<p;++r){a2=s[r]
if(!(a2>=0&&a2<a4))return A.a(a5,a2)
a5[a2]=a5[a2]+1}},
gpo(){var s=this.as,r=A.J(s),q=new A.a6(s,r.h("r(1)").a(new A.qa()),r.h("a6<1>")).ap(0,0,new A.qb(),t.S)
s=this.d.length
return s===0?0:q/s},
bU(){return new A.M(this.pU(),t.g)},
pU(){var s=this
return function(){var r=0,q=2,p=[],o,n,m,l,k,j,i,h,g,f,e,d,c,b,a
return function $async$bU(a0,a1,a2){if(a1===1){p.push(a2)
r=q}for(;;)switch(r){case 0:if(s.c.length===0||s.d.length===0){r=1
break}o=s.y
n=o.length===0
m=n?0:1
l=m+2
r=!n?3:4
break
case 3:o=s.eL(o)
n=o.$ti
r=5
return a0.aS(A.bV(o,n.h("u(i.E)").a(new A.qc(l)),n.h("i.E"),t.i))
case 5:case 4:k=s.z
j=s.as
o=A.Z(B.dH,0,t.rf),n=J.x(o.a),i=o.b,o=new A.y(n,i,A.j(o).h("y<1>")),h=t.zO,g=t.i,f=k
case 6:if(!o.k()){r=7
break}e={}
d=o.c
d=d>=0?new A.m(i+d,n.gn()):A.l(A.E())
e.a=null
e.a=d.a
c=d.b
s.as=A.d([],h)
s.z=k
d=s.hb(c.a,c.b)
b=d.$ti
r=8
return a0.aS(A.bV(d,b.h("u(i.E)").a(new A.qd(e,m,l)),b.h("i.E"),g))
case 8:a=s.nB()
if(a<=s.at){r=6
break}s.at=a
j=s.as
f=s.z
r=6
break
case 7:s.as=j
s.z=f
case 1:return 0
case 2:return a0.c=p.at(-1),3}}}},
hb(a,b){return new A.M(this.l9(a,b),t.g)},
l9(a,b){var s=this
return function(){var r=a,q=b
var p=0,o=2,n=[],m,l,k,j,i,h,g,f,e,d,c,a0,a1,a2,a3,a4,a5,a6
return function $async$hb(a7,a8,a9){if(a8===1){n.push(a9)
p=o}for(;;)A:switch(p){case 0:m=s.y,l=t.i,k=t.bA,j=s.c,i=s.d,h=t.o3,g=0
case 3:if(!(g<4)){p=5
break}f=g<2
e=f?r:0.5
e=s.hZ(f,e,f?q:0.05)
d=e.$ti
p=6
return a7.aS(A.bV(e,d.h("u(i.E)").a(new A.pZ(g)),d.h("i.E"),l))
case 6:c=g+1
if(c===4){p=1
break}e=A.d([],h)
for(d=s.as,a0=d.length,a1=0;a1<d.length;d.length===a0||(0,A.o)(d),++a1){a2=d[a1].a
a3=a2[1]
a4=a2[0]
if(a3>a4&&a2[3]>a2[2]){a5=s.r
a5===$&&A.k()
a6=j.length
if(!(a4>=0&&a4<a6)){A.a(j,a4)
p=1
break A}a4=j[a4];--a3
if(!(a3>=0&&a3<a6)){A.a(j,a3)
p=1
break A}a3=B.a.a8(a5,a4.a,j[a3].c)
a4=s.w
a4===$&&A.k()
a5=a2[2]
a6=i.length
if(!(a5>=0&&a5<a6)){A.a(i,a5)
p=1
break A}a5=i[a5]
a2=a2[3]-1
if(!(a2>=0&&a2<a6)){A.a(i,a2)
p=1
break A}e.push(new A.dV(a3,B.a.a8(a4,a5.a,i[a2].c)))}}e=A.T(e,k)
B.a.F(e,m)
e=s.eL(e)
d=e.$ti
p=7
return a7.aS(A.bV(e,d.h("u(i.E)").a(new A.q_(g)),d.h("i.E"),l))
case 7:case 4:g=c
p=3
break
case 5:case 1:return 0
case 2:return a7.c=n.at(-1),3}}}},
nB(){var s,r,q,p,o,n,m,l,k,j,i,h,g,f=this
for(s=f.as,r=s.length,q=f.d,p=f.c,o=t.S,n=t.i,m=0,l=0;l<s.length;s.length===r||(0,A.o)(s),++l){k=s[l].a
j=k[0]
if(j===k[1]||k[2]===k[3])continue
i=A.w(o,n)
for(;j<k[1];++j){if(!(j>=0&&j<p.length))return A.a(p,j)
f.eD(p[j],i)}h=k[2]
if(!(h>=0&&h<q.length))return A.a(q,h)
g=q[h].a
for(;;){h=k[3]-1
if(!(h>=0&&h<q.length))return A.a(q,h)
if(!(g<q[h].c))break
m+=f.eG(i,g);++g}}s=f.w
s===$&&A.k()
return m/s.length},
eG(a,b){var s,r,q,p
t.Fj.a(a)
s=this.w
s===$&&A.k()
if(!(b<s.length))return A.a(s,b)
r=s[b]
q=a.i(0,r)
if(q==null)s=0
else{s=s.length
p=this.x
p===$&&A.k()
if(!(r>=0&&r<p.length))return A.a(p,r)
p=Math.log(1+q*s/(p[r]+1)/20)
s=p}return s},
mu(){var s,r,q,p,o,n,m,l,k,j,i,h,g,f=this,e=new A.q2(),d=f.b,c=d.a1("form")
c.toString
s=f.a
r=s.a1("text")
r.toString
q=A.w(t.N,t.oG)
for(p=d.b,o=c.b,c=c.c,n=c.length,d=d.a.e,m=t.S,l=0;l<p;++l){if(!(l<n))return A.a(c,l)
k=e.$2(o.i(0,c[l]),d)
if(k!=null){j=q.i(0,k)
if(j==null){j=A.aR(m)
q.m(0,k,j)}i=f.w
i===$&&A.k()
if(!(l<i.length))return A.a(i,l)
j.j(0,i[l])}}d=A.d([],t.kK)
for(c=r.b,p=c.a.length-1,o=s.a.e,h=0;h<p;++h)d.push(q.i(0,e.$2(c.i(0,h),o)))
g=A.w(m,t.Fj)
for(c=s.b,s=t.i,r=r.c,p=r.length,l=0;l<c;++l){if(!(l<p))return A.a(r,l)
o=r[l]
if(!(o<d.length))return A.a(d,o)
o=d[o]
if(o==null)o=B.hE
o=o.gu(o)
while(o.k()){n=o.gn()
j=f.r
j===$&&A.k()
if(!(l<j.length))return A.a(j,l)
j=j[l]
i=g.i(0,j)
if(i==null){i=A.w(m,s)
g.m(0,j,i)
j=i}else j=i
j.m(0,n,0.3)}}return g},
eL(a){return new A.M(this.ml(t.uG.a(a)),t.g)},
ml(a){var s=this
return function(){var r=a
var q=0,p=2,o=[],n,m,l,k,j,i,h,g,f,e,d,c,b,a0,a1,a2,a3
return function $async$eL(a4,a5,a6){if(a5===1){o.push(a6)
q=p}for(;;)A:switch(q){case 0:a3=A.A0(r,1)
n=a3.fH(),m=n.$ti,n=new A.W(n.a(),m.h("W<1>")),m=m.c
case 3:if(!n.k()){q=4
break}l=n.b
q=5
return a4.b=(l==null?m.a(l):l)*0.9,1
case 5:q=3
break
case 4:n=t.S
m=t.Fj
k=A.w(n,m)
j=A.w(n,n)
l=t.i,i=0
case 6:if(!(i<r.length)){q=8
break}for(h=J.x(r[i].a);h.k();){g=h.gn()
f=j.i(0,g)
j.m(0,g,(f==null?0:f)+1)}for(h=a3.jj(i),g=h.length,e=0;e<h.length;h.length===g||(0,A.o)(h),++e){d=h[e]
if(!(i<r.length)){A.a(r,i)
q=1
break A}f=J.al(r[i].a,d.b)
c=k.i(0,f)
if(c==null){c=A.w(n,l)
k.m(0,f,c)}if(!(i<r.length)){A.a(r,i)
q=1
break A}b=J.al(r[i].b,d.c)
f=c.i(0,b)
if(f==null)f=0
c.m(0,b,f+d.a)}q=B.c.B(i,64)===0?9:10
break
case 9:q=11
return a4.b=0.9+0.1*i/r.length,1
case 11:case 10:case 7:++i
q=6
break
case 8:m=A.w(n,m)
for(h=new A.aG(k,k.$ti.h("aG<1,2>")).gu(0);h.k();){g=h.d
b=g.a
f=A.w(n,l)
for(g=g.b.gar(),g=g.gu(g);g.k();){a0=g.gn()
a1=a0.b
if(a1>0.6){a0=a0.a
a2=j.i(0,b)
a2.toString
f.m(0,a0,a1/(a2+2))}}m.m(0,b,f)}s.z=m
case 1:return 0
case 2:return a4.c=o.at(-1),3}}}},
eD(a,b){var s,r,q,p,o,n,m,l,k,j=this
t.Fj.a(b)
for(s=a.a,r=a.c;s<r;++s){q=j.Q
if(q===$){p=j.mu()
j.Q!==$&&A.bp()
j.Q=p
q=p}o=j.r
o===$&&A.k()
if(!(s<o.length))return A.a(o,s)
n=q.i(0,o[s])
m=j.z
if(!(s<o.length))return A.a(o,s)
o=[n,m.i(0,o[s])]
m=o.length
l=0
for(;l<m;++l){k=o[l]
if(k!=null)k.a_(0,new A.q1(b))}}},
hZ(a,b,c){return new A.M(this.mz(a,b,c),t.g)},
mz(a,b,c){var s=this
return function(){var r=a,q=b,p=c
var o=0,n=2,m=[],l,k,j,i,h,g,f,e,d,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8,b9,c0,c1,c2,c3,c4,c5,c6,c7,c8,c9,d0,d1,d2,d3,d4,d5,d6,d7,d8,d9,e0,e1,e2
return function $async$hZ(e3,e4,e5){if(e4===1){m.push(e5)
o=n}for(;;)A:switch(o){case 0:d4=s.c
d5=d4.length
d6=s.d
d7=d6.length
d8=r?Math.min(600,Math.max(60,d7/6|0)):80
d9=d5+1
e0=new Int32Array(d9)
e1=s.as
e2=e1.length
if(e2===0){l=B.a.ap(d4,0,new A.q4(),t.S)
e1=d7+1
k=new Int32Array(e1)
for(e2=d6.length,j=0;j<d7;j=i){i=j+1
h=k[j]
if(!(j<e2)){A.a(d6,j)
o=1
break A}g=d6[j]
if(!(i<e1)){A.a(k,i)
o=1
break A}k[i]=h+g.b}for(e2=d4.length,f=0,j=0,e=0;f<=d5;++f){h=e/l
for(;;){if(j<d7){if(!(j>=0)){A.a(k,j)
o=1
break A}g=k[j]/k[d7]<h}else g=!1
if(!g)break;++j}if(!(f<d9)){A.a(e0,f)
o=1
break A}e0[f]=j
if(f<d5){if(!(f<e2)){A.a(d4,f)
o=1
break A}e+=d4[f].b}}}else{for(d=0;d<e2;++d)for(h=e1[d].a,f=h[0];f<=h[1];++f){g=h[2]
if(!(f>=0&&f<d9)){A.a(e0,f)
o=1
break A}e0[f]=g}if(!(d5<d9)){A.a(e0,d5)
o=1
break}e0[d5]=d7}e1=t.S
a0=B.a.ap(d6,0,new A.q5(),e1)/Math.max(1,B.a.ap(d4,0,new A.q6(),t.E))
a1=2*d8+1
a2=J.eh(4,t.B)
for(a3=0;a3<4;++a3)a2[a3]=new Float32Array(a1)
a4=J.eh(d9,t.cE)
for(a5=0;a5<d9;++a5)a4[a5]=new Float64Array(0)
a6=J.eh(d9,t.kT)
for(a7=0;a7<d9;++a7)a6[a7]=new Int8Array(0)
a8=new A.q7(e0,d8)
d9=t.i,f=0
case 3:if(!(f<=d5)){o=5
break}o=B.c.B(f,16)===0?6:7
break
case 6:o=8
return e3.b=f/d5,1
case 8:case 7:a9=new Float64Array(a1)
B.H.R(a9,0,a1,-1/0)
B.a.m(a4,f,a9)
b0=new Int8Array(a1)
B.a.m(a6,f,b0)
b1=a2[B.c.B(f,4)]
B.h.R(b1,0,a1,0)
if(f>0){b2=A.w(e1,d9)
e2=f-1
if(!(e2<d4.length)){A.a(d4,e2)
o=1
break}s.eD(d4[e2],b2)
for(b3=0;b3<a1;++b3){e2=a8.$1(f)
if(typeof e2!=="number"){e2.a5()
o=1
break A}j=e2+b3
if(j<1||j>d7)continue
e2=j-1
if(e2>>>0!==e2||e2>=d6.length){A.a(d6,e2)
o=1
break A}b4=d6[e2].a
b5=0
for(;;){if(!(e2<d6.length)){A.a(d6,e2)
o=1
break A}if(!(b4<d6[e2].c))break
b5+=s.eG(b2,b4);++b4}b1.$flags&2&&A.f(b1)
if(!(b3<b1.length)){A.a(b1,b3)
o=1
break A}b1[b3]=b5}}for(e2=f===0,b3=0;b3<a1;++b3){h=a8.$1(f)
if(typeof h!=="number"){h.a5()
o=1
break A}j=h+b3
if(j<0||j>d7)continue
if(e2&&j===0){if(!(b3<a1)){A.a(a9,b3)
o=1
break A}a9[b3]=0
continue}for(b6=0;b6<10;++b6){b7=B.ac[b6]
b8=b7.a
b9=b7.b
c0=b7.c
h=b8>0
c1=h&&b9>0?c0:q
if(b8>f||b9>j)continue
g=f-b8
c2=a8.$1(g)
if(typeof c2!=="number"){A.ab(c2)
o=1
break A}c3=j-b9-c2
if(c3<0||c3>=a1)continue
if(!(g>=0&&g<a4.length)){A.a(a4,g)
o=1
break A}g=a4[g]
if(c3>>>0!==c3||c3>=g.length){A.a(g,c3)
o=1
break A}c4=g[c3]
if(c4===-1/0)continue
c5=c4-c1
if(h&&b9>0){for(h=d4.length,c6=0,c7=1;c7<=b8;++c7){g=f-c7
if(!(g>=0&&g<h)){A.a(d4,g)
o=1
break A}c6+=d4[g].b}for(h=d6.length,c8=0,c7=1;c7<=b9;++c7){g=j-c7
if(g>>>0!==g||g>=h){A.a(d6,g)
o=1
break A}c8+=d6[g].b}h=c6*a0
c9=(c8-h)/Math.sqrt(8*((h+c8)/2)+1)
c5+=1.5-Math.min(c9*c9/2,25)-c8*p
for(c7=0;c7<b8;++c7)for(h=f-c7,d0=0;d0<b9;++d0){g=a8.$1(h)
if(typeof g!=="number"){A.ab(g)
o=1
break A}e=j-d0-g
if(e>=0&&e<a1){g=a2[B.c.B(h,4)]
if(e>>>0!==e||e>=g.length){A.a(g,e)
o=1
break A}c5+=g[e]}}}if(c5>a9[b3]){if(!(b3<a1)){A.a(a9,b3)
o=1
break A}a9[b3]=c5
if(!(b3<a1)){A.a(b0,b3)
o=1
break A}b0[b3]=b6}}}if(f>=4)B.a.m(a4,f-4,new Float64Array(0))
case 4:++f
o=3
break
case 5:d1=A.d([],t.zO)
j=d7
f=d5
for(;;){d4=f>0
d6=!d4
if(!(!d6||j>0))break
d9=a8.$1(f)
if(typeof d9!=="number"){A.ab(d9)
o=1
break A}b3=j-d9
d9=!1
if(b3>=0)if(b3<a1)d6=!d6||j>0
else d6=d9
else d6=d9
if(d6){if(!(f>=0&&f<a6.length)){A.a(a6,f)
o=1
break A}d4=a6[f]
if(b3>>>0!==b3||b3>=d4.length){A.a(d4,b3)
o=1
break A}d4=d4[b3]
if(!(d4>=0&&d4<10)){A.a(B.ac,d4)
o=1
break A}d2=B.ac[d4]}else d2=d4?B.hi:B.hg
d3=f-Math.min(d2.a,f)
i=j-Math.min(d2.b,j)
B.a.j(d1,new A.iO([d3,f,i,j]))
j=i
f=d3}d4=t.tk
d4=A.T(new A.bY(d1,d4),d4.h("S.E"))
s.as=d4
case 1:return 0
case 2:return e3.c=m.at(-1),3}}}},
o2(b0){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6=this,a7=a6.b,a8=a7.b,a9=new Int32Array(a8)
for(s=a6.as,r=s.length,q=a6.a,p=a6.c,o=a6.d,n=0,m=0;m<s.length;s.length===r||(0,A.o)(s),++m){l=s[m].a
k=l[3]
j=l[2]
if(k===j)continue
i=o.length
if(!(j>=0&&j<i))return A.a(o,j)
h=o[j].a;--k
if(!(k>=0&&k<i))return A.a(o,k)
g=o[k].c
k=l[1]
j=l[0]
if(k===j){B.C.R(a9,h,g,n)
continue}if(!(j>=0&&j<p.length))return A.a(p,j)
f=q.d6(p[j].a)
k=l[1]-1
if(!(k>=0&&k<p.length))return A.a(p,k)
n=q.d6(p[k].a)
if(f===n)B.C.R(a9,h,g,n)
else a6.mA(l[0],l[1],h,g,a9)}e=a7.a
s=e.x
r=q.a
p=t.N
o=A.T(e.Q,p)
o.push("A program divided this text like \u201c"+r.b+"\u201d. Places can be off by a sentence.")
d=A.ca(new A.aE(b0,e.b,e.c,e.d,e.e,e.f,e.r,e.w,s,r.y,r.z,o))
s=a7.a1("text")
s.toString
c=a7.a1("after")
for(r=c.b,o=c.c,l=o.length,k=s.b,s=s.c,j=s.length,i=d.f,b=0,a=0;a0=a7.gaU(),a1=a0.a.length-1,b<a1;b=a2){a2=b+1
for(;;){a0=a7.gaz()
a1=a0.length
if(!(a2<a1))return A.a(a0,a2)
if(!(a<a0[a2]))break
if(!(b<a1))return A.a(a0,b)
a3=a===a0[b]
if(a!==0){if(!(a>=0&&a<a8))return A.a(a9,a)
a1=a9[a]
a4=a-1
if(!(a4>=0&&a4<a8))return A.a(a9,a4)
a4=a1!==a9[a4]
a1=a4}else a1=!0
if(a1){a1=q.gaU()
if(!(a>=0&&a<a8))return A.a(a9,a)
a1=a1.i(0,a9[a])
d.fs(a1,a3?a7.gdG().i(0,b):"")}else if(a3&&a7.gdG().i(0,b).length!==0){a1=a7.gdG().i(0,b)
a4=i.i(0,"after")
a4.toString
a5=J.ae(a4)
a5.sD(a4,J.mD(a5.gD(a4),a1))}if(!(a>=0&&a<j))return A.a(s,a)
a1=k.i(0,s[a])
a4=a+1
if(a4===a0[a2]){if(!(a<l))return A.a(o,a)
a0=!B.b.q(r.i(0,o[a]),A.t("\\s",!0,!1,!1))}else a0=!1
if(a0){if(!(a<l))return A.a(o,a)
a0=r.i(0,o[a])+" "}else{if(!(a<l))return A.a(o,a)
a0=r.i(0,o[a])}d.di(a1,a0)
a=a4}}for(s=a7.c,r=A.j(s),s=new A.Q(s,s.gl(s),r.h("Q<z.E>")),q=t.a,o=t.s,r=r.h("z.E");s.k();){l=s.d
if(l==null)l=r.a(l)
if(B.hv.q(0,l)||B.b.aD(l,"~"))continue
if(B.b.J(l,"link:"))continue
k=a7.a1(l)
k.toString
j=A.d([],o)
for(a4=k.b,k=k.c,a5=k.length,a=0;a<a8;++a){if(!(a<a5))return A.a(k,a)
j.push(a4.i(0,k[a]))}q.a(j)
k=j.length
a4=i.i(0,"text")
a4.toString
if(k!==J.L(a4))A.l(A.aY("one value for each token",null))
i.m(0,l,j)}a8=d.r
B.a.F(a8,a7.gdU())
s=A.d([],t.AK)
for(b=0;b<a1;++b){r=a7.gaz()
if(!(b<r.length))return A.a(r,b)
r=r[b]
s.push(new A.aQ("milestone",r,r,A.ay(["unit","place","n",a0.i(0,b)],p,p)))}B.a.F(a8,s)
B.a.ah(a8,new A.q9())
return d.cw()},
mA(b6,b7,b8,b9,c0){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4=this,b5=b4.b.a1("after")
b5.toString
s=b9-b8
r=t.i
q=A.af(s+1,-1/0,!1,r)
B.a.m(q,0,0)
p=A.d([],t.uw)
o=t.t
n=A.d([],o)
o=A.d([],o)
for(m=b4.c,l=b6;l<b7;++l){if(!(l>=0&&l<m.length))return A.a(m,l)
o.push(m[l].b)}k=t.S
j=B.a.ap(o,0,new A.q0(),k)
for(o=b5.b,b5=b5.c,i=b5.length,h=t.zp,g=b4.a,l=b6;l<b7;q=a1){if(!(l>=0&&l<m.length))return A.a(m,l)
f=g.d6(m[l].a)
e=A.w(k,r)
d=0
for(;;){if(l<b7){if(!(l<m.length))return A.a(m,l)
c=g.d6(m[l].a)===f}else c=!1
if(!c)break
if(!(l<m.length))return A.a(m,l)
c=m[l]
d+=c.b
b4.eD(c,e);++l}b=d/j*s
c=A.d([],h)
for(a=b8;a<b9;++a)c.push(b4.eG(e,a))
a0=q.length
a1=A.af(a0,-1/0,!1,r)
a2=A.af(a0,0,!1,k)
for(a3=a0-1,a4=b+1,a5=0;a5<a0;++a5){a6=q[a5]
if(a6===-1/0)continue
for(a7=a5;a7<a0;++a7){if(a7>a5){a8=a7-1
if(!(a8<c.length))return A.a(c,a8)
a6+=c[a8]}a9=(a7-a5-b)/Math.sqrt(a4)
if(a7!==a3)if(a7>0){a8=b8+a7-1
if(!(a8<i))return A.a(b5,a8)
a8=B.b.Z(o.i(0,b5[a8])).length!==0
b0=a8}else b0=!1
else b0=!0
a8=b0?2:0
b1=a6-a9*a9/2+a8
if(b1>a1[a7]){B.a.m(a1,a7,b1)
B.a.m(a2,a7,a5)}}}B.a.j(p,a2)
B.a.j(n,f)}for(b2=n.length-1;b2>=0;--b2,s=b3){if(!(b2<p.length))return A.a(p,b2)
b5=p[b2]
if(!(s>=0&&s<b5.length))return A.a(b5,s)
b3=b5[s]
if(!(b2<n.length))return A.a(n,b2)
B.C.R(c0,b8+b3,b8+s,n[b2])}}}
A.qa.prototype={
$1(a){var s=t.zZ.a(a).a
return s[1]>s[0]},
$S:95}
A.qb.prototype={
$2(a,b){var s
A.q(a)
s=t.zZ.a(b).a
return a+s[3]-s[2]},
$S:96}
A.qc.prototype={
$1(a){return A.bm(a)/this.a},
$S:14}
A.qd.prototype={
$1(a){A.bm(a)
return(this.b+this.a.a+a)/this.c},
$S:14}
A.pZ.prototype={
$1(a){return(this.a+A.bm(a)/2)/4},
$S:14}
A.q_.prototype={
$1(a){return(this.a+(1+A.bm(a))/2)/4},
$S:14}
A.q2.prototype={
$2(a,b){var s,r,q,p=A.t("^\\d+$",!0,!1,!1)
if(p.b.test(a))return a
p=A.JH(a,b)
if(p==null)p=a
p=A.e2(p.toLowerCase())
s=A.J(p)
r=A.bv(new A.a6(p,s.h("r(1)").a(new A.q3()),s.h("a6<1>")),0,null)
if(r.length<5)return null
p=A.Y(r,"ph","f")
p=A.Y(p,"th","t")
p=A.Y(p,"ch","k")
s=A.t("[cq]",!0,!1,!1)
p=A.Y(p,s,"k")
s=A.t("[jy]",!0,!1,!1)
p=A.Y(p,s,"i")
s=A.t("[wv]",!0,!1,!1)
q=A.Y(p,s,"u")
return q.length>5?B.b.v(q,0,5):q},
$S:98}
A.q3.prototype={
$1(a){A.q(a)
return a>=97&&a<=122},
$S:7}
A.q1.prototype={
$2(a,b){var s,r
A.q(a)
A.bm(b)
s=this.a
r=s.i(0,a)
if(r==null)r=0
r=Math.max(r,b)
s.m(0,a,r)
return r},
$S:99}
A.q4.prototype={
$2(a,b){return A.q(a)+t.ls.a(b).b},
$S:58}
A.q5.prototype={
$2(a,b){return A.q(a)+t.ls.a(b).b},
$S:58}
A.q6.prototype={
$2(a,b){return A.eL(a)+t.ls.a(b).b},
$S:101}
A.q7.prototype={
$1(a){var s=this.a
if(!(a>=0&&a<s.length))return A.a(s,a)
return s[a]-this.b},
$S:2}
A.q9.prototype={
$2(a,b){var s=t.eJ
return B.c.aj(s.a(a).b,s.a(b).b)},
$S:102}
A.q0.prototype={
$2(a,b){return A.q(a)+A.q(b)},
$S:9}
A.da.prototype={
kJ(a0){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a=null
for(s=a0.split(";"),r=s.length,q=this.c,p=this.d,o=0;o<s.length;s.length===r||(0,A.o)(s),++o){n=s[o].split(" ")
m=n.length
l=m===7
k=a
j=a
i=a
h=a
g=a
f=a
if(l){if(0>=m)return A.a(n,0)
e=n[0]
if(1>=m)return A.a(n,1)
k=n[1]
if(2>=m)return A.a(n,2)
j=n[2]
if(3>=m)return A.a(n,3)
i=n[3]
if(4>=m)return A.a(n,4)
h=n[4]
if(5>=m)return A.a(n,5)
g=n[5]
if(6>=m)return A.a(n,6)
f=n[6]}else e=a
if(!l)throw A.e(A.be("Pattern matching error"))
for(m=A.B(e)+"."+A.B(k)+".",l=A.B(h)+"."+A.B(g)+".",d=0;d<A.cm(i,a);++d){c=m+(A.cm(j,a)+d)
b=l+(A.cm(f,a)+d)
J.by(q.aY(c,new A.oH()),b)
J.by(p.aY(b,new A.oI()),c)}}},
hF(a){var s=B.a.gE(a.split(".")),r=this.b
return r.S(s)?r.i(0,s):this.a},
jK(a){var s,r=this
if(r.a==null){s=r.b
s=s.gad(s)}else s=!0
if(s){s=r.hF(a)
s=s==null?null:s.jK(a)
if(s==null)s=A.d([a],t.s)}else{s=r.c.i(0,a)
if(s==null)s=A.d([a],t.s)}return s},
j2(a){var s,r=this
if(r.a==null){s=r.b
s=s.gad(s)}else s=!0
if(s){s=r.hF(a)
s=s==null?null:s.j2(a)
if(s==null)s=A.d([a],t.s)}else{s=r.d.i(0,a)
if(s==null)s=A.d([a],t.s)}return s}}
A.oH.prototype={
$0(){return A.d([],t.s)},
$S:21}
A.oI.prototype={
$0(){return A.d([],t.s)},
$S:21}
A.oK.prototype={
$0(){var s,r,q,p,o,n,m,l,k=this.a,j=A.d(k.split(";"),t.s)
if(j.length===1){s=B.ey.i(0,k)
return A.Ea(s==null?A.l(A.O('Unknown verse numbering "'+k+'"',null,null)):s)}k=A.oJ(B.a.gE(j))
s=t.N
r=A.w(s,t.qo)
for(q=A.aK(j,1,null,s),p=q.$ti,q=new A.Q(q,q.gl(0),p.h("Q<S.E>")),p=p.h("S.E");q.k();){o=q.d
if(o==null)o=p.a(o)
for(n=B.a.gE(o.split("=")).split(","),m=n.length,l=0;l<m;++l)r.m(0,n[l],A.oJ(B.a.gD(o.split("="))))}q=t.a
return new A.da(k,r,A.w(s,q),A.w(s,q))},
$S:104}
A.aE.prototype={
fT(a){var s
t.a.a(a)
s=A.ht(this.fG(),t.N,t.X)
s.m(0,"notes",a)
return A.zB(s)},
fG(){var s,r=this,q=A.w(t.N,t.X)
q.m(0,"id",r.a)
q.m(0,"title",r.b)
s=r.c
if(s!=null)q.m(0,"author",s)
s=r.d
if(s!=null)q.m(0,"edition",s)
q.m(0,"language",r.e)
q.m(0,"licence",r.f.a)
q.m(0,"attribution",r.r)
q.m(0,"source",r.w)
s=r.x
if(s!=null)q.m(0,"revision",s)
q.m(0,"references",r.y)
s=r.z
if(s!=null)q.m(0,"numbering",s)
s=r.Q
if(s.length!==0)q.m(0,"notes",s)
return q}}
A.aQ.prototype={
fG(){var s,r,q=this,p=A.w(t.N,t.X)
p.m(0,"t",q.a)
s=q.b
p.m(0,"s",s)
r=q.c
if(r!==s)p.m(0,"e",r)
p.m(0,"d",q.d)
return p}}
A.kg.prototype={
kK(a,b){var s,r,q,p,o,n,m,l,k,j,i,h,g=this
for(s=g.e,r=g.b,q=g.c,p=g.d,o=0;n=a.gaU(),o<n.a.length-1;++o){s.m(0,n.i(0,o),1)
B.a.j(r,n.i(0,o))
B.a.j(q,a.gdG().i(0,o))
n=a.gaz()
if(!(o<n.length))return A.a(n,o)
B.a.j(p,n[o])}for(s=a.c,r=A.j(s),s=new A.Q(s,s.gl(s),r.h("Q<z.E>")),q=a.b,p=g.f,n=t.s,r=r.h("z.E");s.k();){m=s.d
if(m==null)m=r.a(m)
if(m==="form"||m==="word"||B.b.aD(m,"~"))continue
l=a.a1(m)
l.toString
k=A.d([],n)
for(j=l.b,l=l.c,i=l.length,h=0;h<q;++h){if(!(h<i))return A.a(l,h)
k.push(j.i(0,l[h]))}p.m(0,m,k)}B.a.F(g.r,a.gdU())},
fs(a,b){var s,r=this,q=r.e.bW(a,new A.oO(),new A.oP()),p=q===1?a:a+"~"+q
B.a.j(r.b,p)
B.a.j(r.c,b)
s=r.f.i(0,"text")
s.toString
B.a.j(r.d,J.L(s))
return p},
cD(a){return this.fs(a,"")},
cc(a,b,c){var s,r,q,p,o,n
t.yz.a(c)
if(this.b.length===0)throw A.e(A.be("token before the first passage"))
s=this.f
r=s.i(0,"text")
r.toString
q=J.L(r)
r=s.i(0,"text")
r.toString
J.by(r,a)
r=s.i(0,"after")
r.toString
J.by(r,b)
for(r=c.gar(),r=r.gu(r);r.k();){p=r.gn()
o=p.b
if(o.length===0)continue
n=s.aY(p.a,new A.oQ())
A.zA(n,q)
J.by(n,o)}},
di(a,b){return this.cc(a,b,B.B)},
jN(a,b){return this.cc(a," ",b)},
nM(a){var s,r,q=this.f.i(0,"after")
q.toString
s=J.ae(q)
r=J.mD(s.gD(q),a)
s.sD(q,r)
return r},
cC(a,b){var s,r,q
t.a.a(b)
s=b.length
r=this.f
q=r.i(0,"text")
q.toString
if(s!==J.L(q))throw A.e(A.aY("one value for each token",null))
r.m(0,a,b)},
cw(){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0=this,a1=a0.f,a2=a1.i(0,"text")
a2.toString
s=J.L(a2)
for(a2=new A.d9(a1,a1.r,a1.e,A.j(a1).h("d9<2>"));a2.k();)A.zA(a2.d,s)
a2=t.N
r=A.w(a2,t.p)
A.yg(r,"refs",a0.b)
A.yg(r,"leads",a0.c)
q=A.T(a0.d,t.S)
q.push(s)
r.m(0,"starts",J.eT(B.n.gA(new Uint32Array(A.ak(q)))))
q=a0.a
p=new A.oN(a0,A.w(a2,a2),q.y==="lexicon")
o=A.ht(a1,a2,t.a)
n=t.s
m=A.d([],n)
l=a1.i(0,"text")
l.toString
l=J.x(l)
while(l.k())m.push(p.$1(l.gn()))
o.m(0,"form",m)
k=a1.i(0,"lemma")
if(k!=null){m=A.d([],n)
for(l=J.x(k),j=q.e;l.k();)m.push(A.dv(l.gn(),j))
o.m(0,"lemma~",m)}for(m=B.ai.gu(B.ai);m.k();){l=m.gn()
i=a1.i(0,l)
if(i!=null){j=A.d([],n)
for(h=J.x(i);h.k();)j.push(A.dv(h.gn(),"en"))
o.m(0,l+"~",j)}}a1=o.i(0,"form")
a1.toString
g=a0.ct(a1)
if(g!=null)o.m(0,"word",g)
for(a1=A.j(o),n=new A.aG(o,a1.h("aG<1,2>")).gu(0);n.k();){f=n.d
m=f.a
l=f.b
A.GW(r,m,l,m!=="after"&&!B.ai.q(0,m)&&!B.hz.q(0,m)&&!B.b.J(m,"link:"))}r.m(0,"annotations",B.l.M(B.k.d3(a0.r,null)))
e=A.w(a2,t.L)
for(n=r.$ti.h("aG<1,2>"),m=new A.aG(r,n).gu(0),l=t.t,d=0;m.k();){f=m.d
j=f.a
h=f.b.length
e.m(0,j,A.d([d,h],l))
d=(d+h+3&4294967292)>>>0}a1=A.T(new A.b2(o,a1.h("b2<1>")),a2)
c=B.l.M(B.k.d3(A.ay(["info",q,"tokens",s,"layers",a1,"sections",e],a2,t.K),null))
a1=c.length
b=(12+a1+3&4294967292)>>>0
a=new Uint8Array(b+d)
B.d.a6(a,0,B.a2.M("FOLIO1\n\n"))
a2=A.aN(a,0,null)
a2.$flags&2&&A.f(a2,11)
a2.setUint32(8,a1,!0)
B.d.a6(a,12,c)
for(a1=new A.aG(r,n).gu(0);a1.k();){f=a1.d
a2=e.i(0,f.a)
a2.toString
B.d.a6(a,b+J.al(a2,0),f.b)}return a},
ct(a){var s,r,q,p,o,n,m,l,k
t.a.a(a)
s=this.f
r=s.i(0,"after")
r.toString
q=this.d
p=A.J(q)
p=A.hu(new A.ai(q,p.h("b(1)").a(new A.oM()),p.h("ai<1,b>")),t.S)
s=s.i(0,"text")
s.toString
p.j(0,J.L(s)-1)
s=J.X(a)
o=A.af(s.gl(a),"",!1,t.N)
for(q=J.X(r),n=!1,m=0;m<s.gl(a);m=k){l=m
for(;;){if(!(q.i(r,l).length===0&&!p.q(0,l)))break;++l}n=B.cK.k7(n,l>m)
k=l+1
B.a.m(o,m,J.Df(s.a8(a,m,k)))}return n?o:null}}
A.oO.prototype={
$1(a){return A.q(a)+1},
$S:2}
A.oP.prototype={
$0(){return 1},
$S:4}
A.oQ.prototype={
$0(){return A.d([],t.s)},
$S:21}
A.oN.prototype={
$1(a){var s=this.b,r=s.i(0,a)
if(r==null){r=this.c&&B.b.q(a," ")?"":A.dv(a,this.a.a.e)
s.m(0,a,r)
s=r}else s=r
return s},
$S:11}
A.oM.prototype={
$1(a){return A.q(a)-1},
$S:2}
A.pJ.prototype={
gl(a){return this.a.length-1},
i(a,b){var s,r,q,p,o,n=this,m=n.c
if(m===$){s=A.af(n.a.length-1,null,!1,t.x)
n.c!==$&&A.bp()
n.c=s
m=s}if(!(b>=0&&b<m.length))return A.a(m,b)
r=m[b]
if(r==null){r=n.a
q=r.length
if(!(b<q))return A.a(r,b)
p=r[b]
o=b+1
if(!(o<q))return A.a(r,o)
o=B.j.a3(A.aj(n.b,p,r[o]))
B.a.m(m,b,o)
r=o}return r}}
A.fc.prototype={}
A.bu.prototype={
ct(a){var s,r=this.d,q=r.$1(a)
q.toString
q=J.xc(q)
s=r.$1(a).byteOffset
r=r.$1(a)
r.toString
return J.yS(q,s,J.L(r)/4|0)},
f7(a){var s=this.ct(a+".o"),r=this.d.$1(a+".s")
r.toString
return new A.pJ(s,r)},
gaU(){var s,r=this,q=r.f
if(q===$){s=r.f7("refs")
r.f!==$&&A.bp()
r.f=s
q=s}return q},
gdG(){var s,r=this,q=r.r
if(q===$){s=r.f7("leads")
r.r!==$&&A.bp()
r.r=s
q=s}return q},
gaz(){var s,r=this,q=r.w
if(q===$){s=r.ct("starts")
r.w!==$&&A.bp()
r.w=s
q=s}return q},
gne(){var s,r,q,p=this,o=p.x
if(o===$){s=A.w(t.N,t.S)
for(r=0;q=p.gaU(),r<q.a.length-1;++r)s.m(0,q.i(0,r),r)
p.x!==$&&A.bp()
p.x=s
o=s}return o},
gdU(){var s,r,q,p,o,n,m,l,k=this,j=k.y
if(j===$){s=A.d([],t.AK)
r=k.d.$1("annotations")
r.toString
r=J.x(t.W.a(B.k.ak(B.j.a3(r),null)))
q=t.f
p=t.N
while(r.k()){o=q.a(r.gn())
n=A.n(o.i(0,"t"))
m=A.q(o.i(0,"s"))
l=A.dY(o.i(0,"e"))
if(l==null)l=A.q(o.i(0,"s"))
s.push(new A.aQ(n,m,l,q.a(o.i(0,"d")).dZ(0,p,p)))}k.y!==$&&A.bp()
k.y=s
j=s}return j},
a1(a){var s,r=this.c
if(!r.q(r,a))return null
r=this.e
s=r.i(0,a)
if(s==null){s=new A.oS(this,a).$0()
r.m(0,a,s)
r=s}else r=s
return r},
d6(a){var s,r,q,p=this.gaU().a.length-1-1
for(s=0;s<p;){r=B.c.K(s+p+1,1)
q=this.gaz()
if(!(r<q.length))return A.a(q,r)
if(q[r]<=a)s=r
else p=r-1}return s},
e2(a){var s,r,q,p,o=this.gne().i(0,a)
if(o!=null)return A.d([o],t.t)
s=a+"."
r=A.d([],t.t)
for(q=0;p=this.gaU(),q<p.a.length-1;++q)if(B.b.J(p.i(0,q),s))r.push(q)
return r}}
A.oR.prototype={
$1(a){var s,r=t.pC.a(this.a.i(0,A.n(a))),q=r==null?null:J.aq(r,t.S)
if(q==null)return null
r=this.b
s=this.c
if(r+q.i(0,0)+q.i(0,1)>s.length)throw A.e(B.aA)
return A.aj(s,r+q.i(0,0),r+q.i(0,0)+q.i(0,1))},
$S:75}
A.oS.prototype={
$0(){var s,r,q,p,o=this.b,n=this.a,m=n.d,l=m.$1(o+".c")
l.toString
s=o+".d"
r=m.$1(s)!=null
q=n.f7(o)
p=n.b
l=q.a.length-1<=65536?J.D6(B.d.gA(l),l.byteOffset,p):J.yS(B.d.gA(l),l.byteOffset,p)
p=r?n.ct(o+".n"):null
if(r)n.ct(o+".p")
m.$1(s)
return new A.fc(q,l,p)},
$S:106}
A.vK.prototype={
$1(a){return a.gcM()===0?"heading":", heading"},
$S:6}
A.vL.prototype={
$1(a){var s=t.s,r=A.d(a.split("."),s),q=B.a.gE(r),p=B.eE.i(0,q)
s=A.d([p==null?q:p],s)
if(r.length>1)s.push(A.aK(r,1,null,t.N).T(0,":"))
return B.a.T(s," ")},
$S:11}
A.wU.prototype={
$1(a){return A.n(a).length!==0},
$S:5}
A.wV.prototype={
$2(a,b){var s=t.dI
s.a(a)
s.a(b)
return B.c.aj(a.a[0],b.a[0])},
$S:108}
A.wW.prototype={
$2(a,b){var s,r
A.q(a)
A.q(b)
s=this.b
r=this.a.a.a[0]
return Math.abs(a-s+1-r)<=Math.abs(b-s+1-r)?a:b},
$S:9}
A.x_.prototype={
$1(a){var s
if(a.gfW()>0){s=a.i(0,1)
s.toString}else s=this.a.a
return s},
$S:6}
A.uw.prototype={
$1(a){var s
if(a>=0){s=this.a
s=a<s.length&&B.b.q("\u03b1\u03b5\u03b9\u03bf\u03c5\u03b7\u03c9",s[a].a.toLowerCase())}else s=!1
return s},
$S:7}
A.u8.prototype={
$1(a){return A.FU(A.n(a),this.a)},
$S:11}
A.u7.prototype={
$1(a){return t.vX.a(a).b.aN(0,B.b3.giR())},
$S:109}
A.qx.prototype={
kT(a,b,c){var s,r,q,p,o=this,n=a.a.e,m=t.t,l=A.d([],m)
for(s=o.a.b,r=s.a.length-1,q=0;q<r;++q)l.push(b.aY(A.BT(s.i(0,q),n),new A.qz(b)))
s=t.L
s.a(l)
o.c!==$&&A.G()
o.c=l
m=A.d([],m)
l=o.b
r=l==null
q=0
for(;;){p=r?null:l.b.a.length-1
if(!(q<(p==null?0:p)))break
m.push(b.aY("="+l.b.i(0,q),new A.qA(b)));++q}s.a(m)
o.d!==$&&A.G()
o.d=m},
i(a,b){var s,r,q,p=this,o=p.b
A:{if(o!=null){s=o.b
r=o.c
if(!(b<r.length))return A.a(r,b)
r=s.i(0,r[b]).length!==0
s=r
q=o}else{q=null
s=!1}if(s){s=p.d
s===$&&A.k()
r=q.c
if(!(b<r.length))return A.a(r,b)
r=r[b]
if(!(r<s.length))return A.a(s,r)
r=s[r]
s=r
break A}s=p.c
s===$&&A.k()
r=p.a.c
if(!(b<r.length))return A.a(r,b)
r=r[b]
if(!(r<s.length))return A.a(s,r)
r=s[r]
s=r
break A}return s}}
A.qz.prototype={
$0(){return this.a.a},
$S:4}
A.qA.prototype={
$0(){return this.a.a},
$S:4}
A.wg.prototype={
$1(a){return B.a.aT(this.a,a)},
$S:10}
A.wd.prototype={
$2(a,b){A.n(a)
return A.q(b)<0||this.a<0},
$S:111}
A.we.prototype={
$2(a,b){var s,r
A.n(a)
A.q(b)
s=this.a.i(0,a)
s.toString
r=this.b
if(!(b>=0&&b<r.length))return A.a(r,b)
return B.a.j(s,r[b])},
$S:53}
A.wf.prototype={
$2(a,b){var s,r,q,p,o
A.n(a)
t.a.a(b)
s=J.ae(b)
if(s.bk(b,new A.wc()))return
r=A.d([],t.s)
for(s=s.gu(b),q=this.b,p=a==="frame";s.k();){o=s.gn()
if(o.length===0)o=""
else o=p?A.Gr(o,q):A.AV(o,q)
r.push(o)}this.a.a.cC(a,r)},
$S:113}
A.wc.prototype={
$1(a){return A.n(a).length===0},
$S:5}
A.uz.prototype={
$1(a){return" "+A.B(a.i(0,0))+" "},
$S:6}
A.uU.prototype={
$1(a){var s=a.i(0,0)
s.toString
return this.a+B.b.bE(s,4,"0")},
$S:6}
A.w9.prototype={
$1(a){return new A.m(t.fD.a(a).a+1,this.a)},
$S:114}
A.wa.prototype={
$0(){return new A.m(1,this.a)},
$S:115}
A.wb.prototype={
$2(a,b){var s=t.fD
s.a(a)
s.a(b)
return b.a>a.a?b:a},
$S:116}
A.uJ.prototype={
$1(a){A.q(a)
return a===768?769:a},
$S:2}
A.u5.prototype={
$2(a,b){var s,r,q,p,o,n,m
for(s=this.a,r=s.length,q=this.b,p=q.length,o=0;o<3;++o){n=a+o
if(n>=r||b+o>=p)return o>0
if(!(n<r))return A.a(s,n)
n=s[n]
m=b+o
if(!(m>=0&&m<p))return A.a(q,m)
if(n!==q[m])return!1}return!0},
$S:42}
A.it.prototype={
$1(a){return this.jX(t.eP.a(a))},
jX(a){var s=0,r=A.a5(t.N),q,p=this,o
var $async$$1=A.a0(function(b,c){if(b===1)return A.a2(c,r)
for(;;)switch(s){case 0:o=B.j
s=3
return A.C(p.a.$1(a),$async$$1)
case 3:q=o.a3(c)
s=1
break
case 1:return A.a3(q,r)}})
return A.a4($async$$1,r)},
ei(a,b){var s=0,r=A.a5(t.a),q,p=this,o,n,m,l,k,j,i,h,g,f,e,d
var $async$ei=A.a0(function(c,a0){if(c===1)return A.a2(a0,r)
for(;;)switch(s){case 0:j=t.np
i=j.h("a6<z.E>")
g=A
f=A
e=A
d=new A.lc()
s=3
return A.C(p.a.$1(a),$async$ei)
case 3:h=g.T(new f.a6(new e.dO(d.d0(a0).a,j),j.h("r(z.E)").a(new A.tr(b)),i),i.h("i.E"))
B.a.ah(h,new A.ts())
j=A.d([],t.s)
for(i=h.length,o=t.L,n=0;n<h.length;h.length===i||(0,A.o)(h),++n){m=h[n]
if(m.ay==null)m.fh()
l=m.ay
if(l==null)k=null
else{l=l.a
k=new A.bD(B.f)
k.ci(l,B.f,null,null)}l=k==null?null:k.X()
l=o.a(l==null?$.BX():l)
j.push(new A.dX(!1).co(l,0,null,!0))}q=j
s=1
break
case 1:return A.a3(q,r)}})
return A.a4($async$ei,r)}}
A.tr.prototype={
$1(a){t.c.a(a)
return a.CW&&B.b.aD(a.a,this.a)},
$S:40}
A.ts.prototype={
$2(a,b){var s=t.c
return B.b.aj(s.a(a).a,s.a(b).a)},
$S:117}
A.bL.prototype={}
A.u6.prototype={
$0(){var s=0,r=A.a5(t.P),q=this,p,o,n,m,l,k,j,i
var $async$$0=A.a0(function(a,b){if(a===1)return A.a2(b,r)
for(;;)switch(s){case 0:p=q.a,o=q.b,n=q.c,m=q.d
case 2:if(!(l=p.a,l<o.length)){s=3
break}p.a=l+1
k=B.a
j=n
i=l
s=4
return A.C(m.$1(o[l]),$async$$0)
case 4:k.m(j,i,b)
s=2
break
case 3:return A.a3(null,r)}})
return A.a4($async$$0,r)},
$S:118}
A.v6.prototype={
$0(){return new A.aE("sblgnt","Novum Testamentum Graece",null,"SBL Greek New Testament, with MACULA Greek morphology and glosses","grc",A.bb("CC-BY-4.0"),"SBLGNT \xa9 2010 Society of Biblical Literature and Logos Bible Software, CC BY 4.0. MACULA Greek Linguistic Datasets \xa9 Biblica, Inc., available at https://github.com/Clear-Bible/macula-greek/, CC BY 4.0. Glosses \xa9 Cherith Analytics, by Andi Wu, CC BY 4.0","https://github.com/Clear-Bible/macula-greek",null,"bible",null,B.ef)},
$S:1}
A.v7.prototype={
$2(a,b){var s=0,r=A.a5(t.U),q,p,o
var $async$$2=A.a0(function(c,d){if(c===1)return A.a2(d,r)
for(;;)switch(s){case 0:p=A
o=B.Q
s=3
return A.C(b.$1(A.aP("https://raw.githubusercontent.com/Clear-Bible/macula-greek/main/SBLGNT/tsv/macula-greek-SBLGNT.tsv")),$async$$2)
case 3:q=p.Bx(o.M(d),a)
s=1
break
case 1:return A.a3(q,r)}})
return A.a4($async$$2,r)},
$S:3}
A.v8.prototype={
$0(){return new A.aE("wlc","Biblia Hebraica",null,"Westminster Leningrad Codex, with Open Scriptures morphology from MACULA Hebrew","hbo",A.bb("CC-BY-4.0"),"Westminster Leningrad Codex, tanach.us. Morphology: Open Scriptures Hebrew Bible Project, CC BY 4.0. MACULA Hebrew Linguistic Datasets \xa9 Biblica, Inc., available at https://github.com/Clear-Bible/macula-hebrew/, CC BY 4.0. Glosses \xa9 Cherith Analytics, by Andi Wu, CC BY 4.0","https://github.com/Clear-Bible/macula-hebrew",null,"bible",null,B.d1)},
$S:1}
A.vj.prototype={
$2(a,b){var s=0,r=A.a5(t.U),q,p,o
var $async$$2=A.a0(function(c,d){if(c===1)return A.a2(d,r)
for(;;)switch(s){case 0:p=A
o=B.Q
s=3
return A.C(b.$1(A.aP("https://media.githubusercontent.com/media/Clear-Bible/macula-hebrew/main/WLC/tsv/macula-hebrew.tsv")),$async$$2)
case 3:q=p.Bx(o.M(d),a)
s=1
break
case 1:return A.a3(q,r)}})
return A.a4($async$$2,r)},
$S:3}
A.vn.prototype={
$0(){return new A.aE("lxx-swete","Septuaginta",null,"H. B. Swete, The Old Testament in Greek, with Morpheus morphology","grc",A.bb("CC-BY-SA-4.0"),"Swete, transcribed by the Open Greek and Latin Project (First1KGreek), prepared by nathans/lxx-swete, CC BY-SA 4.0. Morphology: QuantForgeSoftware/lxx with Morpheus, CC BY-SA 4.0","https://github.com/nathans/lxx-swete",null,"bible","lxx;GEN,EXO,LEV,NUM,DEU,2SA,2KI,1CH,2CH,HOS,MIC,JOL,ZEC,MAL,EZK,ISA,DAN=eng",B.dF)},
$S:1}
A.vo.prototype={
$2(a,b){var s=0,r=A.a5(t.U),q,p,o,n,m,l,k,j,i,h,g,f
var $async$$2=A.a0(function(c,d){if(c===1)return A.a2(d,r)
for(;;)switch(s){case 0:g=B.ag.gae()
f=A.T(g,A.j(g).h("i.E"))
g=A.d([],t.pW)
for(p=f.length,o=0;o<f.length;f.length===p||(0,A.o)(f),++o)g.push(A.aP("https://raw.githubusercontent.com/"+("nathans/lxx-swete/master/data/"+f[o]+".txt")))
for(p=t.N,n=A.Z(f,0,p),m=J.x(n.a),l=n.b,n=new A.y(m,l,A.j(n).h("y<1>"));n.k();){k=n.c
k=k>=0?new A.m(l+k,m.gn()):A.l(A.E())
g.push(A.aP("https://raw.githubusercontent.com/"+("QuantForgeSoftware/lxx/main/data/morph-morpheus/"+B.b.bE(""+(k.a+1),3,"0")+"-"+A.B(B.ag.i(0,k.b))+".txt")))}s=3
return A.C(A.j2(g,b),$async$$2)
case 3:j=d
g=A.d([],t.Bn)
for(p=A.Z(f,0,p),n=J.x(p.a),m=p.b,p=new A.y(n,m,A.j(p).h("y<1>")),l=J.X(j);p.k();){k=p.c
k=k>=0?new A.m(m+k,n.gn()):A.l(A.E())
i=k.a
k=B.ag.i(0,k.b)
k.toString
h=l.i(j,i)
g.push(new A.iL(l.i(j,f.length+i),k,h))}q=A.IW(g,a)
s=1
break
case 1:return A.a3(q,r)}})
return A.a4($async$$2,r)},
$S:3}
A.vp.prototype={
$0(){return new A.aE("bdb","Hebrew and English Lexicon (Brown, Driver, Briggs)",null,"Open Scriptures Hebrew Lexicon","hbo",A.bb("CC-BY-4.0"),"Open Scriptures Hebrew Bible Project, CC BY 4.0. Text in the public domain","https://github.com/openscriptures/HebrewLexicon",null,"lexicon",null,B.dR)},
$S:1}
A.vq.prototype={
$2(a,b){var s=0,r=A.a5(t.U),q,p,o,n
var $async$$2=A.a0(function(c,d){if(c===1)return A.a2(d,r)
for(;;)switch(s){case 0:p=A
s=3
return A.C(b.$1(A.aP("https://raw.githubusercontent.com/openscriptures/HebrewLexicon/master/BrownDriverBriggs.xml")),$async$$2)
case 3:o=d
s=4
return A.C(b.$1(A.aP("https://raw.githubusercontent.com/openscriptures/HebrewLexicon/master/LexicalIndex.xml")),$async$$2)
case 4:n=d
s=5
return A.C(b.$1(A.aP("https://raw.githubusercontent.com/openscriptures/HebrewLexicon/master/AugIndex.xml")),$async$$2)
case 5:q=p.IS(o,n,d,a)
s=1
break
case 1:return A.a3(q,r)}})
return A.a4($async$$2,r)},
$S:3}
A.vr.prototype={
$0(){return new A.aE("odenet","OdeNet, Offenes Deutsches Wordnet",null,"Synonyms, wider and narrower terms, and English words with the same meaning","de",A.bb("CC-BY-SA-4.0"),"Melanie Siegel and Francis Bond, OdeNet 1.4, Hochschule Darmstadt, CC BY-SA 4.0. English words from the Open English WordNet 2025, CC BY 4.0","https://github.com/hdaSprachtechnologie/odenet",null,"lexicon",null,B.dN)},
$S:1}
A.vs.prototype={
$0(){return new A.aE("oewn","Open English WordNet",null,"Meanings, synonyms, wider and narrower terms, and German words with the same meaning","en",A.bb("CC-BY-SA-4.0"),"Open English WordNet 2025, English WordNet Community, CC BY 4.0, derived from Princeton WordNet. German words from OdeNet 1.4, CC BY-SA 4.0","https://en-word.net",null,"lexicon",null,B.t)},
$S:1}
A.vt.prototype={
$0(){var s=null
return new A.aE("aquifer-dictionary","Aquifer Open Bible Dictionary",s,s,"en",A.bb("CC-BY-SA-4.0"),"Mission Mutual, adapted from Tyndale Open Bible Dictionary \xa9 2023 Tyndale House Publishers, CC BY-SA 4.0","https://github.com/BibleAquifer/AquiferOpenBibleDictionary",s,"lexicon",s,B.t)},
$S:1}
A.v9.prototype={
$2(a,b){var s,r=A.d([],t.s)
for(s=1;s<=26;++s)r.push(B.b.bE(""+s,3,"0"))
return A.mt(a,b,"AquiferOpenBibleDictionary",r)},
$S:3}
A.va.prototype={
$0(){return new A.aE("aquifer-notes","Aquifer Open Study Notes",null,null,"en",A.bb("CC-BY-SA-4.0"),"Mission Mutual, adapted from Tyndale Open Study Notes \xa9 2023 Tyndale House Publishers, CC BY-SA 4.0","https://github.com/BibleAquifer/AquiferOpenStudyNotes",null,"commentary","eng",B.t)},
$S:1}
A.vb.prototype={
$2(a,b){var s,r=A.d([],t.s)
for(s=1;s<=66;++s)r.push(B.b.bE(""+s,2,"0"))
return A.mt(a,b,"AquiferOpenStudyNotes",r)},
$S:3}
A.vc.prototype={
$0(){return new A.aE("masnavi-1","Masnavi-ye Ma\u02bfnavi, book 1","Jal\u0101l al-D\u012bn R\u016bm\u012b","Ganjoor","fa",A.bb("CC-BY-NC-SA-4.0"),"Ganjoor, https://ganjoor.net, CC BY-NC-SA 4.0","https://github.com/ganjoor/ganjoor-data",null,"plain",null,B.dU)},
$S:1}
A.vd.prototype={
$2(a,b){var s=0,r=A.a5(t.U),q,p,o,n,m,l,k,j,i,h,g
var $async$$2=A.a0(function(c,d){if(c===1)return A.a2(d,r)
for(;;)switch(s){case 0:m=t.f
j=J
i=t.W
h=m
g=B.k
s=3
return A.C(b.$1(A.aP("https://raw.githubusercontent.com/ganjoor/ganjoor-data/main/poets/moulavi/masnavi/daftar1/_cat.json")),$async$$2)
case 3:l=j.aq(i.a(h.a(g.ak(d,null)).i(0,"Poems")),m)
k=A.d([],t.pW)
for(p=A.j(l),o=new A.Q(l,l.gl(l),p.h("Q<z.E>")),p=p.h("z.E");o.k();){n=o.d
k.push(A.aP("https://raw.githubusercontent.com/"+("ganjoor/ganjoor-data/main/poets"+A.B((n==null?p.a(n):n).i(0,"FullUrl"))+".json")))}j=A
i=J
s=4
return A.C(A.j2(k,b),$async$$2)
case 4:q=j.IV(i.xf(d,A.Ib(),m),a,"1")
s=1
break
case 1:return A.a3(q,r)}})
return A.a4($async$$2,r)},
$S:3}
A.ve.prototype={
$0(){return new A.aE("munqidh","al-Munqidh min al-\u1e0dal\u0101l","Ab\u016b \u1e24\u0101mid al-Ghaz\u0101l\u012b","OpenITI 0505Ghazali.Munqidh.Shamela0009246","ar",A.bb("CC-BY-NC-SA-4.0"),"OpenITI corpus, CC BY-NC-SA 4.0","https://github.com/OpenITI/0525AH",null,"plain",null,B.t)},
$S:1}
A.vf.prototype={
$2(a,b){var s=0,r=A.a5(t.U),q,p
var $async$$2=A.a0(function(c,d){if(c===1)return A.a2(d,r)
for(;;)switch(s){case 0:p=A
s=3
return A.C(b.$1(A.aP("https://raw.githubusercontent.com/OpenITI/0525AH/master/data/0505Ghazali/0505Ghazali.Munqidh/0505Ghazali.Munqidh.Shamela0009246-ara1")),$async$$2)
case 3:q=p.IX(d,a)
s=1
break
case 1:return A.a3(q,r)}})
return A.a4($async$$2,r)},
$S:3}
A.vg.prototype={
$0(){return new A.aE("bsb","Berean Standard Bible",null,"With the translation tables, which link every word to the Hebrew and Greek","en",A.bb("LicenseRef-Public-Domain"),"The Holy Bible, Berean Standard Bible, BSB is produced in cooperation with Bible Hub, Discovery Bible, unfoldingWord, Bible Aquifer, OpenBible.com, and the Berean Bible Translation Committee. Dedicated to the public domain","https://bereanbible.com",null,"bible","eng",B.dx)},
$S:1}
A.vh.prototype={
$2(a,b){var s=0,r=A.a5(t.U),q,p,o
var $async$$2=A.a0(function(c,d){if(c===1)return A.a2(d,r)
for(;;)switch(s){case 0:p=A
o=B.Q
s=3
return A.C(b.$1(A.aP("https://bereanbible.com/bsb_tables.tsv")),$async$$2)
case 3:q=p.IT(o.M(d),a)
s=1
break
case 1:return A.a3(q,r)}})
return A.a4($async$$2,r)},
$S:3}
A.vi.prototype={
$0(){return new A.aE("quran","\u0627\u0644\u0642\u0631\u0622\u0646 \u0627\u0644\u0643\u0631\u064a\u0645",null,"Tanzil, simple text with vowel signs","ar",A.bb("CC-BY-3.0"),"Tanzil Quran Text, \xa9 2007-2021 Tanzil Project, CC BY 3.0, https://tanzil.net","https://quran-json.risanb.com/text/simple/",null,"plain",null,B.di)},
$S:1}
A.vk.prototype={
$2(a,b){var s=0,r=A.a5(t.U),q,p
var $async$$2=A.a0(function(c,d){if(c===1)return A.a2(d,r)
for(;;)switch(s){case 0:p=A
s=3
return A.C(b.$1(A.aP("https://quran-json.risanb.com/text/simple/quran.json")),$async$$2)
case 3:q=p.yq(d,a)
s=1
break
case 1:return A.a3(q,r)}})
return A.a4($async$$2,r)},
$S:3}
A.vl.prototype={
$0(){return new A.aE("bubenheim","Der edle Qur\u2019an","Frank Bubenheim, Nadeem Elyas",null,"de",A.bb("LicenseRef-QuranEnc"),"QuranEnc.com, translation of Frank Bubenheim and Dr. Nadeem Elyas","https://quranenc.com/en/browse/german_bubenheim",null,"plain",null,B.dp)},
$S:1}
A.vm.prototype={
$2(a,b){var s=0,r=A.a5(t.U),q,p
var $async$$2=A.a0(function(c,d){if(c===1)return A.a2(d,r)
for(;;)switch(s){case 0:p=A
s=3
return A.C(b.$1(A.aP("https://quran-json.risanb.com/translations/de-bubenheim/quran.json")),$async$$2)
case 3:q=p.yq(d,a)
s=1
break
case 1:return A.a3(q,r)}})
return A.a4($async$$2,r)},
$S:3}
A.us.prototype={
$0(){var s=this,r=s.d,q=A.bb(r),p=s.e,o=A.j(p).h("b2<1>")
o=A.bV(new A.b2(p,o),o.h("c(i.E)").a(new A.ur()),o.h("i.E"),t.N).T(0,", ")
return new A.aE(s.a,s.b,null,"For finding dictionary forms",s.c,q,"Universal Dependencies 2.16: "+o+", "+B.b.fA(B.b.fA(A.Y(r,"-"," "),"CC BY NC SA","CC BY-NC-SA"),"CC BY SA","CC BY-SA"),"https://universaldependencies.org/",null,"forms",null,B.t)},
$S:1}
A.ur.prototype={
$1(a){return"UD_"+A.n(a)},
$S:11}
A.ut.prototype={
$2(a,b){var s=0,r=A.a5(t.U),q,p=this,o,n,m,l
var $async$$2=A.a0(function(c,d){if(c===1)return A.a2(d,r)
for(;;)switch(s){case 0:m=A.d([],t.s)
o=p.a,o=new A.aG(o,A.j(o).h("aG<1,2>")).gu(0)
case 3:if(!o.k()){s=4
break}n=o.d
l=m
s=5
return A.C(b.$1(A.aP("https://raw.githubusercontent.com/UniversalDependencies/UD_"+n.a+"/r2.16/"+n.b+"-ud-train.conllu")),$async$$2)
case 5:l.push(d)
s=3
break
case 4:q=A.IU(a,m)
s=1
break
case 1:return A.a3(q,r)}})
return A.a4($async$$2,r)},
$S:3}
A.uD.prototype={
$0(){var s=this
return new A.aE(s.a,s.b,s.c,null,"en",A.bb("LicenseRef-Public-Domain"),"Public domain, from risan/quran-json","https://quran-json.risanb.com/translations/"+s.d+"/",null,"plain",null,B.t)},
$S:1}
A.uE.prototype={
$2(a,b){var s=0,r=A.a5(t.U),q,p=this,o
var $async$$2=A.a0(function(c,d){if(c===1)return A.a2(d,r)
for(;;)switch(s){case 0:o=A
s=3
return A.C(b.$1(A.aP("https://quran-json.risanb.com/"+("translations/"+p.a)+"/quran.json")),$async$$2)
case 3:q=o.yq(d,a)
s=1
break
case 1:return A.a3(q,r)}})
return A.a4($async$$2,r)},
$S:3}
A.ug.prototype={
$0(){var s=this
return new A.aE(s.a,s.b,null,s.c,s.d,A.bb("LicenseRef-Public-Domain"),"Public domain, from eBible.org","https://ebible.org/details.php?id="+s.e,null,"bible",s.f,B.t)},
$S:1}
A.uh.prototype={
$2(a,b){var s=0,r=A.a5(t.U),q,p=this,o
var $async$$2=A.a0(function(c,d){if(c===1)return A.a2(d,r)
for(;;)switch(s){case 0:o=A
s=3
return A.C(b.ei(A.aP("https://ebible.org/Scriptures/"+p.a+"_usfm.zip"),".usfm"),$async$$2)
case 3:q=o.J_(d,a,p.b)
s=1
break
case 1:return A.a3(q,r)}})
return A.a4($async$$2,r)},
$S:3}
A.uS.prototype={
$0(){var s=this
return new A.aE(s.a,s.b,null,s.c,s.d,A.bb("CC-BY-4.0"),"Data created by www.STEPBible.org based on work at Tyndale House Cambridge, CC BY 4.0","https://github.com/STEPBible/STEPBible-Data",null,"lexicon",null,B.t)},
$S:1}
A.uT.prototype={
$2(a,b){var s=0,r=A.a5(t.U),q,p=this,o
var $async$$2=A.a0(function(c,d){if(c===1)return A.a2(d,r)
for(;;)switch(s){case 0:o=A
s=3
return A.C(b.$1(A.aP("https://raw.githubusercontent.com/"+("STEPBible/STEPBible-Data/master/Lexicons/"+A.FL(2,p.a,B.j,!1)))),$async$$2)
case 3:q=o.IY(d,a)
s=1
break
case 1:return A.a3(q,r)}})
return A.a4($async$$2,r)},
$S:3}
A.v0.prototype={
$0(){var s,r,q=this,p=q.b,o="Wiktionary: "+q.c
o=p?o+", with German definitions":o+", with English definitions"
s=A.bb("CC-BY-SA-4.0")
r=p?"German":"English"
p=p?"de":"en"
return new A.aE(q.a,o,null,"Meanings, etymology and related words, as of December 2026",q.d,s,"Contributors of the "+r+" Wiktionary, CC BY-SA 4.0. Read out by Wiktextract (Tatu Ylonen, LREC 2022), kaikki.org","https://"+p+".wiktionary.org",null,"lexicon",null,B.t)},
$S:1}
A.uZ.prototype={
$0(){var s=this
return new A.aE(s.a,s.b,null,s.c,s.d,A.bb("CC-BY-SA-4.0"),s.e,"https://github.com/ubsicap/ubs-open-license",null,"lexicon",null,B.t)},
$S:1}
A.v_.prototype={
$2(a,b){var s=0,r=A.a5(t.U),q,p=this,o,n
var $async$$2=A.a0(function(c,d){if(c===1)return A.a2(d,r)
for(;;)switch(s){case 0:o=A
s=3
return A.C(b.$1(A.aP("https://raw.githubusercontent.com/"+(u.b+p.a))),$async$$2)
case 3:n=d
s=4
return A.C(b.$1(A.aP("https://raw.githubusercontent.com/"+(u.b+p.b))),$async$$2)
case 4:q=o.IZ(n,d,a)
s=1
break
case 1:return A.a3(q,r)}})
return A.a4($async$$2,r)},
$S:3}
A.w6.prototype={
$1(a){return A.q(a)+1},
$S:2}
A.w7.prototype={
$0(){return 1},
$S:4}
A.wh.prototype={
$1(a){return B.b.J(A.n(a),"#META#Header#End#")},
$S:5}
A.w8.prototype={
$0(){return A.d([],t.s)},
$S:21}
A.wi.prototype={
$1(a){var s=a.i(0,1)
s.toString
return s},
$S:6}
A.w_.prototype={
$0(){return A.d([],t.s)},
$S:21}
A.w0.prototype={
$1(a){var s,r
t.D.a(a)
if(a instanceof A.fu){s=this.a
r=A.t("\\s+",!0,!1,!1)
r=A.Y(a.a,r," ")
s.a+=r}else if(a instanceof A.dQ){s=a.b.c
if(B.hI.q(0,s))return
if(s==="sense"){s=this.a
r=a.k5("n")
r="\n"+(r==null?"":r)+" "
s.a+=r}s=a.b$
B.a.a_(s.a,s.$ti.h("~(1)").a(this))}},
$S:121}
A.vY.prototype={
$1(a){var s
A.n(a)
s=A.BS(A.cm(a,null))
return s==null?a:s},
$S:11}
A.vZ.prototype={
$1(a){var s=B.ex.i(0,a.i(0,1)),r=s==null
if(r)this.a.aK("unknown entity "+A.B(a.i(0,0)))
if(r){r=a.i(0,0)
r.toString}else r=s
return r},
$S:6}
A.f6.prototype={
aK(a){return this.b.bW(a,new A.nD(),new A.nE())}}
A.nD.prototype={
$1(a){return A.q(a)+1},
$S:2}
A.nE.prototype={
$0(){return 1},
$S:4}
A.v2.prototype={
$1(a){return t.r7.a(a).a<=this.a},
$S:122}
A.w1.prototype={
$1(a){return B.b.Z(A.n(a))},
$S:11}
A.w2.prototype={
$1(a){var s=this.a
return B.a.q(s,a)?B.a.aT(s,a):A.l(A.O('The table has no column "'+a+'"',null,null))},
$S:10}
A.w3.prototype={
$0(){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c=this,b=c.a,a=b.b
if(a.length===0)return
s=J.al(B.a.gE(a),c.b)==="Greek"
r=s?c.c:c.d
a=A.d([],t.fl)
for(q=b.b,p=q.length,o=c.e,n=0;n<q.length;q.length===p||(0,A.o)(q),++n){m=q[n]
l=J.X(m)
if(l.i(m,o).length!==0)a.push(A.Ji(l.i(m,r)))}B.a.bu(a)
q=c.f
k=B.a.j8(b.b,new A.w4(q))
p=b.a
l=t.d_
j=k>0?A.d([new A.m(B.b.v(p,0,B.b.jg(p,"."))+".0",B.a.a8(b.b,0,k)),new A.m(b.a,B.a.h0(b.b,k))],l):A.d([new A.m(p,b.b)],l)
for(p=j.length,l=c.w,i=c.x,h=c.y,g=c.r,f=t.S,n=0;n<j.length;j.length===p||(0,A.o)(j),++n){e=j[n]
d=A.T(q,f)
d.push(l)
A.FY(g,e.a,e.b,d,new A.w5(a,r,o,s),h,i)}b.b=A.d([],t.tZ)},
$S:0}
A.w4.prototype={
$1(a){var s
t.a.a(a)
s=this.a
if(0>=s.length)return A.a(s,0)
return B.b.q(J.al(a,s[0]),"reftext")},
$S:123}
A.w5.prototype={
$1(a){var s,r,q,p,o,n=this
t.a.a(a)
s=J.X(a)
r=A.BE(s.i(a,n.b))
if(r==null)r=-1
q=B.a.aT(n.a,r)+1
if(q===0||s.i(a,n.c).length===0)s=B.B
else{r=n.d
p=r?"grc":"hbo"
s=B.b.fA(s.i(a,n.c),A.t("(?<=\u05c3.*)[\u05e4\u05e1]$",!0,!1,!1),"")
o=t.N
o=A.ay(["link:@"+p,""+q+":"+A.dv(s,r?"grc":"hbo")],o,o)
s=o}return s},
$S:124}
A.wn.prototype={
$1(a){var s,r,q,p,o,n,m=A.d([],t.s)
for(s=a.length,r=this.a,q=3;q<=s;q+=3){p=r.i(0,B.b.v(a,0,q))
if(p!=null){o=p.length!==0
n=p}else{n=null
o=!1}if(o)m.push(n)}return B.a.T(m," \u203a ")},
$S:11}
A.wo.prototype={
$1(a){var s,r,q,p,o,n,m
for(s=A.t("(\\S+)(\\s*)",!0,!1,!1).am(0,a),s=new A.b_(s.a,s.b,s.c),r=this.a,q=t.F;s.k();){p=s.d
o=(p==null?q.a(p):p).b
n=o.length
if(1>=n)return A.a(o,1)
m=o[1]
m.toString
if(2>=n)return A.a(o,2)
o=o[2]
n=o
n.toString
if(B.b.q(n,"\n"))o="\n"
else{o=o
o.toString}r.di(m,o)}},
$S:30}
A.wm.prototype={
$1(a){this.a.nM("\n")
this.b.$1(a)},
$S:30}
A.wj.prototype={
$1(a){return!J.H(a,"-")},
$S:125}
A.wk.prototype={
$1(a){return B.b.J(A.n(a),this.a)},
$S:5}
A.wl.prototype={
$1(a){return A.n(a).length!==0},
$S:5}
A.uI.prototype={
$2(a,b){return A.cm(B.b.v(this.a,a,b),null)},
$S:9}
A.uG.prototype={
$1(a){var s,r,q=a.i(0,2)
q.toString
switch(a.i(0,1)){case"N":q=""
break
case"S":s=A.AW(q)
r=s==null?null:A.BS(B.c.I(s,1000))
if(!(r==null))q=A.Iu(r,"bible")
break
case"L":q=B.a.gE(q.split("<"))
break
default:break}return q},
$S:6}
A.tT.prototype={
au(b0){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5=this,a6="about",a7="verse",a8={},a9=new A.as("")
a8.a=a6
s=new A.tU(a8,a5,a9)
r=$.Cr().am(0,b0)
q=A.T(r,A.j(r).h("i.E"))
for(r=A.Z(q,0,t.F),p=J.x(r.a),o=r.b,r=new A.y(p,o,A.j(r).h("y<1>")),n=b0.length,m=a5.d,l=a5.a,k=a5.b,j=a5.f,i="",h="",g=!1,f="";r.k();){e=r.c
e=e>=0?new A.m(o+e,p.gn()):A.l(A.E())
d=e.b.b
c=d.length
if(2>=c)return A.a(d,2)
b=d[2]
b.toString
if(3>=c)return A.a(d,3)
a=d[3]==="*"
c=d[0].length
e=e.a+1
a0=q.length
if(e<a0){if(!(e>=0))return A.a(q,e)
e=q[e].b.index}else e=n
a1=B.b.v(b0,d.index+c,e)
if(f.length!==0){if(a&&b===f){e=a9.a
d=A.t("\\s+",!0,!1,!1)
a2=B.b.Z(A.Y(e.charCodeAt(0)==0?e:e,d," "))
a9.a=""
if(f!=="x"&&a2.length!==0)B.a.j(j,new A.m(m.a.length,a2))
if(a8.a==="verse")a5.cu(a1,g)
f=""}else if(!B.hB.q(0,b)){e=B.a.gE(a1.split("|"))
a9.a+=e}continue}A:{if(("f"===b||"fe"===b||"x"===b||"ef"===b)&&!a){if(a8.a==="heading")s.$0()
f=b
break A}if("id"===b){a5.cX()
i=B.a.gE(B.b.bK(B.b.Z(a1),A.t("\\s",!0,!1,!1))).toUpperCase()
a8.a=a6
break A}e=i.length===0||B.ht.q(0,i)
if(e)break A
if("c"===b){s.$0()
a5.cX()
h=B.a.gE(B.b.bK(B.b.Z(a1),A.t("\\s",!0,!1,!1)))
a8.a=a6
break A}if("v"===b){s.$0()
a5.cX()
a3=A.t("^\\s*(\\d+)([a-z]?)(?:[-\u2013,]\\S*)?\\s*",!0,!1,!1).aW(a1)
if(a3==null){l.aK("verse without a number")
continue}e=a3.b
if(0>=e.length)return A.a(e,0)
d=e[0]
d.toString
if(B.b.q(d,A.t("[-\u2013,]",!0,!1,!1)))l.aK("several verses in one")
d=e.length
if(1>=d)return A.a(e,1)
c=e[1]
if(2>=d)return A.a(e,2)
a5.c=i+"."+h+"."+A.B(c)+A.B(e[2])
a8.a=a7
e=B.b.L(a1,e.index+e[0].length)
c=A.t("^\\s*[\\[(]\\d+[:,]\\d+[\\])]\\s*",!0,!1,!1)
a5.cu(A.fX(e,c,"",0),g)
break A}if("d"===b){s.$0()
if(a5.c==null||a8.a!=="verse"){a5.cX()
a5.c=i+"."+h+".0"}a8.a=a7
a5.cu(a1,g)
break A}if("w"===b&&a8.a==="verse"){if(a){a5.cu(a1,g)
continue}a4=a1.split("|")
e=a4.length
a3=null
if(e>1&&k){d=A.t('strong="([GH]\\d+[a-z]?)',!0,!1,!1)
if(1>=e)return A.a(a4,1)
d=d.aW(a4[1])
if(!(d==null)){e=d.b
if(1>=e.length)return A.a(e,1)
e=e[1]
a3=e}}a5.iy(B.a.gE(a4),g,a3)
break A}e=$.CD()
e=e.b.test(b)
if(e){s.$0()
a8.a="heading"
a9.a+=a1
break A}e=$.CJ()
e=e.b.test(b)
if(e){s.$0()
a8.a="parallels"
l.aK("list of parallel passages")
break A}e=$.Cv()
e=e.b.test(b)
if(e){s.$0()
a8.a=a6
break A}if(b==="add")g=!a
e=a8.a
if(e==="verse"){if(!a){e=$.x6()
e=e.b.test(b)}else e=!1
if(e)m.a+=" "
a5.cu(B.a.gE(a1.split("|")),g)}else{if(e==="heading"){e=$.x6()
e=!e.b.test(b)}else e=!1
if(e){e=B.a.gE(a1.split("|"))
a9.a+=e}else{e=$.x6()
if(e.b.test(b)){s.$0()
e=a5.c==null
a8.a=e?a6:a7
if(!e){m.a+=" "
a5.cu(a1,g)}}}}}}s.$0()
a5.cX()},
iy(a,b,c){var s,r,q,p,o,n,m,l=this.d,k=l.a,j=k.length
l.a=k+a
if(!b&&c==null)return
for(l=$.eS().am(0,a),l=new A.b_(l.a,l.b,l.c),k=c!=null,s=this.e,r=t.N,q=t.F;l.k();){p=l.d
o=(p==null?q.a(p):p).b
n=o.index
o=o[0].length
m=A.w(r,r)
if(k)m.m(0,"strong",c)
if(b)m.m(0,"supplied","yes")
B.a.j(s,new A.cD(j+(n+o),m,j+n))}},
cu(a,b){return this.iy(a,b,null)},
cX(){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5=this,a6=a5.c
a5.c=null
s=a5.d
r=s.a
q=r.charCodeAt(0)==0?r:r
s.a=""
s=a5.e
r=A.T(s,t.r7)
p=a5.f
o=A.T(p,t.jr)
n=B.b.ed(q).length
m=A.d([],t.s)
for(l=a5.r,k=l.length,j=n!==0,i=0;i<l.length;l.length===k||(0,A.o)(l),++i){h=l[i]
if(!j||h.a<n)m.push(h.b)}k=A.d([],t.wt)
for(j=l.length,g=n>0,i=0;i<l.length;l.length===j||(0,A.o)(l),++i){h=l[i]
if(g&&h.a>=n)k.push(new A.m(0,h.b))}B.a.bi(s)
B.a.bi(p)
if(a6==null)return
B.a.bi(l)
B.a.F(l,k)
s=q.length
p=s+1
l=t.S
f=A.af(p,0,!1,l)
for(e=0,k="";e<s;++e){j=k.length
B.a.m(f,e,j)
g=q[e]
if(B.b.Z(g).length===0&&g!=="\xa0"){d=B.b.q1(B.b.L(q,e))
if(j!==0)c=f[e]>0&&B.b.aD(k.charCodeAt(0)==0?k:k," ")
else c=!0
j=!0
if(!c)if(d.length!==0){j=A.t("^[,.;:!?)]",!0,!1,!1)
j=j.b.test(d)}if(j)continue
k+=" "}else k+=g}B.a.m(f,s,k.length)
b=k.charCodeAt(0)==0?k:k
s=$.eS()
if(!s.b.test(b)){if(B.b.Z(b).length===0)a5.a.aK("verse without text")
return}a=a5.a.a
s=a.f.i(0,"text")
s.toString
a0=J.L(s)
s=A.d([],t.o)
for(k=r.length,i=0;i<r.length;r.length===k||(0,A.o)(r),++i){a1=r[i]
j=a1.c
if(!(j>=0&&j<p))return A.a(f,j)
j=f[j]
g=a1.a
if(!(g>=0&&g<p))return A.a(f,g)
s.push(new A.cD(f[g],a1.b,j))}r=A.d([],t.t)
for(k=o.length,i=0;i<o.length;o.length===k||(0,A.o)(o),++i){j=o[i].a
if(!(j>=0&&j<p))return A.a(f,j)
r.push(f[j])}a2=A.j8(a,a6,b,s,r)
for(s=m.length,r=a.r,p=t.N,i=0;i<m.length;m.length===s||(0,A.o)(m),++i)B.a.j(r,new A.aQ("head",a0,a0,A.ay(["text",m[i]],p,p)))
for(s=A.Z(a2,0,l),m=J.x(s.a),l=s.b,s=new A.y(m,l,A.j(s).h("y<1>"));s.k();){k=s.c
k=k>=0?new A.m(l+k,m.gn()):A.l(A.E())
e=k.a
a3=k.b
a4=a3>a0?a3-1:a0
if(!(e>=0&&e<o.length))return A.a(o,e)
B.a.j(r,new A.aQ("note",a4,a4+1,A.ay(["text",o[e].b],p,p)))}}}
A.tU.prototype={
$0(){var s=this.c,r=s.a,q=A.t("\\s+",!0,!1,!1),p=B.b.Z(A.Y(r.charCodeAt(0)==0?r:r,q," "))
s.a=""
if(p.length===0)return
if(this.a.a!=="heading")return
s=this.b
if(s.c==null)r=0
else{r=s.d.a
r=B.b.ed(r.charCodeAt(0)==0?r:r).length}B.a.j(s.r,new A.m(r,p))},
$S:0}
A.wt.prototype={
$1(a){A.n(a)
return a===u.h||B.b.J(a,"A program analysed the words: ")},
$S:5}
A.hW.prototype={
geq(){var s,r=this,q=r.c
if(q===$){s=new A.pS(r).$0()
r.c!==$&&A.bp()
r.c=s
q=s}return q},
pv(a){var s,r,q,p,o,n,m=this.geq().aF(0)
B.a.bu(m)
s=this.a.b
r=A.DU([0,s],t.S)
for(q=1;q<a;++q)r.j(0,B.a.bB(m,new A.pW(B.c.aG(s*q,a)),new A.pX(this)))
p=A.T(r,r.$ti.c)
B.a.bu(p)
s=A.d([],t.hC)
for(q=0;o=q+1,n=p.length,o<n;q=o){if(!(q<n))return A.a(p,q)
s.push(new A.m(p[q],p[o]))}return s},
aI(a,b,c){return new A.M(this.pT(a,b,c),t.v9)},
pT(a,b,c){var s=this
return function(){var r=a,q=b,p=c
var o=0,n=2,m=[],l,k,j,i,h,g,f,e,d,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8,b9,c0,c1,c2,c3,c4,c5,c6,c7,c8,c9,d0,d1
return function $async$aI(d2,d3,d4){if(d3===1){m.push(d4)
o=n}for(;;)A:switch(o){case 0:d0=t.N
d1=A.w(d0,t.a)
for(l=["lemma","pos","morph","head","relation"],k=l.length,j=p-q,i=0;i<k;++i)d1.m(0,l[i],A.af(j,"",!1,d0))
h=A.Hj(r)
o=3
return d2.b=B.fA,1
case 3:d0=s.a
l=d0.a1("text")
l.toString
k=d0.a1("after")
k.toString
g=s.nD()
f=t.DY,e=t.F,d0=d0.a.e,d=l.b,l=l.c,a0=l.length,a1=k.b,k=k.c,a2=k.length,a3=t.s,a4=t.sj,a5=t.r_,a6=t.t,a7=q
case 4:if(!(a7<p)){o=6
break}a8=A.d([],a3)
a9=A.d([],a4)
b0=A.d([],a5)
b1=A.d([],a6)
for(b2=a7;b2<p;){B.a.j(b0,b2===a7||s.geq().q(0,b2)?!0:null)
B.a.j(b1,b2)
if(!(b2>=0&&b2<a0)){A.a(l,b2)
o=1
break A}b3=d.i(0,l[b2])
if(!(b2<a2)){A.a(k,b2)
o=1
break A}b4=A.IA(d0,b3,a1.i(0,k[b2]))
B.a.j(a8,d.i(0,l[b2])+b4)
b5=B.b.L(a1.i(0,k[b2]),b4.length)
B.a.j(a9,B.b.J(b5,A.t("\\s",!0,!1,!1)))
for(b3=$.C9().am(0,b5),b3=new A.b_(b3.a,b3.b,b3.c),b6=b5.length;b3.k();){b7=b3.d
b8=(b7==null?e.a(b7):b7).b
if(0>=b8.length){A.a(b8,0)
o=1
break A}b9=b8[0]
b9.toString
B.a.j(a8,b9)
b8=b8.index+b8[0].length
if(b8<b6){if(!(b8>=0)){A.a(b5,b8)
o=1
break A}b8=B.b.Z(b5[b8]).length===0}else b8=!1
B.a.j(a9,b8)
B.a.j(b0,null)
B.a.j(b1,-1)}++b2
c0=b2-a7
if(c0>=200){b3=$.yB()
b3=b3.b.test(b5)||s.geq().q(0,b2)}else b3=!1
if(b3||c0>=500)break}b3=J.x(h.$3(a8,a9,b0)),b6=(a7-q)/j,c1=B.e0
case 7:if(!b3.k()){o=8
break}c2=b3.gn()
if(c2!=null)c1=c2
o=9
return d2.b=new A.m(b6,null),1
case 9:o=7
break
case 8:for(b3=A.Z(c1,0,f),b6=J.x(b3.a),b8=b3.b,b3=new A.y(b6,b8,A.j(b3).h("y<1>"));b3.k();){b9=b3.c
b9=b9>=0?new A.m(b8+b9,b6.gn()):A.l(A.E())
c3=b9.a
c4=b9.b
if(!(c3>=0&&c3<b1.length)){A.a(b1,c3)
o=1
break A}b9=b1[c3]
if(b9<0)continue
c5=b9-q
c6=c4.b
if(c6==null)c6=""
b9=d1.i(0,"lemma")
b9.toString
J.dw(b9,c5,g?A.Ja(c6):c6)
b9=d1.i(0,"pos")
b9.toString
c7=c4.c
if(c7==null)c7=""
c8=B.eB.i(0,c7)
J.dw(b9,c5,c8==null?c7.toLowerCase():c8)
b9=d1.i(0,"morph")
b9.toString
J.dw(b9,c5,c4.d)
c9=c4.f
if(c9!=null){if(c9>>>0!==c9||c9>=b1.length){A.a(b1,c9)
o=1
break A}b9=b1[c9]<0}else b9=!0
if(b9)continue
b9=d1.i(0,"relation")
b9.toString
c7=c4.r
if(c7==null)c7=""
J.dw(b9,c5,c7.toLowerCase())
if(c9!==c3){b9=d1.i(0,"head")
b9.toString
if(c9>>>0!==c9||c9>=b1.length){A.a(b1,c9)
o=1
break A}J.dw(b9,c5,""+b1[c9])}}case 5:a7=b2
o=4
break
case 6:o=10
return d2.b=new A.m(1,d1),1
case 10:case 1:return 0
case 2:return d2.c=m.at(-1),3}}}},
nD(){var s=this.a
if(B.b.J(s.a.e,"la")){s=s.b
s=s<2000?s:2000
s=A.zj(s,null,t.S).aN(0,new A.pT(this))}else s=!1
return s},
o1(a){var s,r,q,p,o,n,m,l,k,j="A program analysed the words: ",i="lemma",h=new A.pV(t.EC.a(a)),g=this.a,f=g.a,e=A.d([],t.s)
for(s=f.Q,r=s.length,q=0;q<s.length;s.length===r||(0,A.o)(s),++q){p=s[q]
if(p!==u.h&&!B.b.J(p,j))e.push(p)}e.push(j+this.b+". Expect errors, most of all in the syntax.")
o=A.oL(g,f.fT(e))
g=g.c
if(!(g.q(g,i)&&!A.J5(f)))o.cC(i,h.$1(i))
for(g=["pos","morph","head","relation"],e=g.length,s=o.f,r=t.a,q=0;q<e;++q){n=g[q]
m=h.$1(n)
l=J.ae(m)
if(l.aN(m,new A.pU())){r.a(m)
l=l.gl(m)
k=s.i(0,"text")
k.toString
if(l!==J.L(k))A.l(A.aY("one value for each token",null))
s.m(0,n,m)}}return o.cw()}}
A.pS.prototype={
$0(){var s,r,q,p,o,n,m,l,k,j,i,h=this.a.a,g=h.a1("after")
g.toString
s=t.S
r=A.aR(s)
for(q=h.gdU(),p=q.length,o=t.t,n=0;n<q.length;q.length===p||(0,A.o)(q),++n){m=q[n]
if(m.a==="head")r.F(0,A.d([m.b,m.c],o))}s=A.aR(s)
for(q=h.b,p=g.b,g=g.c,o=g.length,l=1;l<h.gaU().a.length-1;++l){k=h.gaz()
if(!(l<k.length))return A.a(k,l)
j=k[l]
k=!1
if(j>0)if(j<q){k=$.yB()
i=j-1
if(!(i<o))return A.a(g,i)
i=p.i(0,g[i])
k=k.b.test(i)}if(k)s.j(0,j)}s.F(0,r)
return s},
$S:61}
A.pW.prototype={
$1(a){return A.q(a)>=this.a},
$S:7}
A.pX.prototype={
$0(){return this.a.a.b},
$S:4}
A.pT.prototype={
$1(a){var s,r
A.q(a)
s=this.a.a.a1("text")
r=s.b
s=s.c
if(!(a>=0&&a<s.length))return A.a(s,a)
return B.b.q(r.i(0,s[a]),"v")},
$S:7}
A.pV.prototype={
$1(a){var s,r,q,p,o=A.d([],t.s)
for(s=this.a,r=s.length,q=0;q<s.length;s.length===r||(0,A.o)(s),++q){p=s[q].i(0,a)
p.toString
B.a.F(o,p)}return o},
$S:126}
A.pU.prototype={
$1(a){return A.n(a).length!==0},
$S:5}
A.uN.prototype={
$3(a,b,c){t.a.a(a)
t.DP.a(b)
return A.AY(this.a,a,t.CV.a(c))},
$S:50}
A.uO.prototype={
$3(a,b,c){return new A.M(this.jY(t.a.a(a),t.DP.a(b),t.CV.a(c)),t.A4)},
jY(a,b,c){var s=this
return function(){var r=a,q=b,p=c
var o=0,n=1,m=[],l,k,j,i,h,g,f,e,d,a0,a1
return function $async$$3(a2,a3,a4){if(a3===1){m.push(a4)
o=n}for(;;)switch(o){case 0:if(s.a){l=A.d([],t.s)
for(k=r.length,j=s.b,i=t.I,h=0;h<r.length;r.length===k||(0,A.o)(r),++h){g=r[h]
f=i.a(new A.uM())
l.push(A.JA(g,j,f,0))}e=l}else e=r
l=s.c
t.a.a(e)
t.DP.a(q)
t.iG.a(p)
k=e.length
if(k===q.length)k=p.length!==k
else k=!0
if(k)A.l(A.aY("Each word needs one entry in every list",null))
k=A.d([],t.t)
d=new A.mI(l,e,k)
d.kr(l,e,q,p)
case 2:j=d.f
if(j){i=j
j=!1}else{j=d.e
j===$&&A.k()
j=j.k()
i=d.f=!j}if(!j){o=3
break}o=4
return a2.b=null,1
case 4:o=2
break
case 3:a0=d.r
if(a0===$){if(i){j=d.d
j===$&&A.k()
a1=l.lR(e,k,j)}else a1=A.l(A.be("The analysis is not finished"))
d.r!==$&&A.bp()
a0=d.r=a1}o=5
return a2.b=a0,1
case 5:return 0
case 1:return a2.c=m.at(-1),3}}}},
$S:50}
A.uM.prototype={
$1(a){var s=a.b
if(1>=s.length)return A.a(s,1)
return A.B(s[1])+"\u02bc"},
$S:6}
A.wv.prototype={
$1(a){var s
if(a>=0){s=this.a
s=a<s.length&&B.b.q("aeiouyAEIOUY",s[a])}else s=!1
return s},
$S:7}
A.vT.prototype={
$1(a){var s=0,r=A.a5(t.p),q,p=2,o=[],n=[],m=this,l,k,j,i,h,g,f
var $async$$1=A.a0(function(b,c){if(b===1){o.push(c)
s=p}for(;;)switch(s){case 0:s=3
return A.C(m.b.be(A.xE("GET",a)),$async$$1)
case 3:f=c
if(f.b!==200)throw A.e(A.kM(a.p(0)+" answered "+f.b))
j=A.d([],t.k)
l=new A.ce(j)
j=new A.cj(A.bQ(f.w,"stream",t.K),t.yQ)
p=4
i=m.a,h=m.c
case 7:s=9
return A.C(j.k(),$async$$1)
case 9:if(!c){s=8
break}k=j.gn()
J.by(l,k)
g=i.a+J.L(k)
i.a=g
h.$1(g)
s=7
break
case 8:n.push(6)
s=5
break
case 4:n=[2]
case 5:p=2
s=10
return A.C(j.b8(),$async$$1)
case 10:s=n.pop()
break
case 6:q=l.bt()
s=1
break
case 1:return A.a3(q,r)
case 2:return A.a2(o.at(-1),r)}})
return A.a4($async$$1,r)},
$S:49}
A.vS.prototype={
$1(a){return this.k_(t.eP.a(a))},
k_(a){var s=0,r=A.a5(t.p),q,p=this,o
var $async$$1=A.a0(function(b,c){if(b===1)return A.a2(c,r)
for(;;)switch(s){case 0:s=3
return A.C(p.a.$1(a),$async$$1)
case 3:o=c
p.b.m(0,a.p(0),B.at.M(o))
q=o
s=1
break
case 1:return A.a3(q,r)}})
return A.a4($async$$1,r)},
$S:49}
A.kL.prototype={
p(a){return this.a}}
A.x1.prototype={
$1(a){return A.n(a).length===0},
$S:5}
A.cL.prototype={}
A.aT.prototype={}
A.fd.prototype={}
A.c7.prototype={}
A.vR.prototype={
$1(a){var s=0,r=A.a5(t.xX),q,p=this,o,n
var $async$$1=A.a0(function(b,c){if(b===1)return A.a2(c,r)
for(;;)switch(s){case 0:s=3
return A.C(p.a.be(A.xE("GET",A.aP(a))),$async$$1)
case 3:o=c
n=o.b
if(n!==200)throw A.e(A.kM(a+" answered "+n))
q=o.w
s=1
break
case 1:return A.a3(q,r)}})
return A.a4($async$$1,r)},
$S:129}
A.vO.prototype={
$2(a,b){var s
t.xX.a(a)
s=A.j(a)
return new A.iw(s.h("h<b>(an.T)").a(new A.vP(this.a,this.b,this.c,b)),a,s.h("iw<an.T,h<b>>"))},
$S:130}
A.vP.prototype={
$1(a){var s,r,q=this
t.L.a(a)
s=q.a
r=s.a+J.L(a)
s.a=r
q.b.$1(B.m.o8(r/(q.c.c*1e6),0,1)*q.d)
return a},
$S:66}
A.vQ.prototype={
jZ(a){var s=0,r=A.a5(t.p),q,p=this,o,n,m
var $async$$1=A.a0(function(b,c){if(b===1)return A.a2(c,r)
for(;;)switch(s){case 0:o=A.d([],t.k)
n=new A.ce(o)
m=J
s=4
return A.C(p.a.$1(p.b.f+"/"+a),$async$$1)
case 4:s=3
return A.C(m.D9(c,J.Da(n)),$async$$1)
case 3:q=n.bt()
s=1
break
case 1:return A.a3(q,r)}})
return A.a4($async$$1,r)},
$1(a){return this.jZ(a)},
$S:131}
A.vN.prototype={
$1(a){var s=this.a.$1(0.85+a*0.15000000000000002)
return s},
$S:34}
A.qg.prototype={
bU(){return new A.M(this.pW(),t.g)},
pW(){var s=this
return function(){var r=0,q=1,p=[],o,n,m,l,k,j,i,h,g
return function $async$bU(a,b,c){if(b===1){p.push(c)
r=q}for(;;)switch(r){case 0:h=s.a
g=!A.Iv(h,s.b)
r=g?2:3
break
case 2:o=s.b
n=t.N
m=t.S
l=A.d([],t.o3)
k=A.d([],t.zO)
j=new A.pY(h,o,A.zR(h,!0),A.zR(o,!1),A.w(n,m),A.w(n,m),l,A.w(m,t.Fj),k)
j.kQ(h,o,s.c)
o=j.bU()
k=o.$ti
r=4
return a.aS(A.bV(o,k.h("u(i.E)").a(new A.qh()),k.h("i.E"),t.i))
case 4:if(j.gpo()===0)throw A.e(A.O('"'+h.a.a+'" and "'+s.b.a.a+'" have nothing in common',null,null))
s.b=A.cw(j.o2(s.b.a.a+"-as-"+h.a.a))
case 3:i=A.EG(h,s.b,s.c)
o=i.bU()
n=o.$ti
r=5
return a.aS(A.bV(o,n.h("u(i.E)").a(new A.qi(g)),n.h("i.E"),t.i))
case 5:n=A.oL(s.b,null)
o=i.c
o===$&&A.k()
n.cC("link:"+h.a.a,o)
n=n.cw()
s.e!==$&&A.G()
s.e=n
return 0
case 1:return a.c=p.at(-1),3}}}}}
A.qh.prototype={
$1(a){return A.bm(a)/2},
$S:14}
A.qi.prototype={
$1(a){A.bm(a)
return this.a?(1+a)/2:a},
$S:14}
A.mT.prototype={
kt(a){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d=this,c=a.d
if(c.i(0,"general.architecture")!=="bert")throw A.e(B.cc)
s=new A.mX(a)
r=A.q(s.$1("embedding_length"))
d.a!==$&&A.G()
d.a=r
q=A.q(s.$1("attention.head_count"))
d.c!==$&&A.G()
d.c=q
p=new A.mW(a,A.eL(c.i(0,"bert.attention.layer_norm_epsilon")))
o=new A.mV(d,a)
c=A.cI(a,"token_embd.weight",r)
d.d!==$&&A.G()
d.d=c
c=A.cI(a,"position_embd.weight",r)
d.e!==$&&A.G()
d.e=c
c=new Float32Array(r)
d.f!==$&&A.G()
d.f=c
r=a.e.i(0,"token_types.weight")
if(r!=null)r.c9(0,c)
c=t.ra.a(p.$1("token_embd_norm"))
d.r!==$&&A.G()
d.r=c
c=d.w
r=d.b
n=0
for(;;){q=s.$1("block_count")
if(typeof q!=="number")return A.ab(q)
if(!(n<q))break
m="blk."+n
l=o.$1(m+".ffn_up")
q=o.$1(m+".attn_q")
k=o.$1(m+".attn_k")
j=o.$1(m+".attn_v")
i=o.$1(m+".attn_output")
h=p.$1(m+".attn_output_norm")
g=m+".ffn_down"
f=A.cI(a,g+".weight",l.a.d)
g=A.cI(a,g+".bias",null).aF(0)
e=new A.bk(f,g)
e.ep(f,g,r)
B.a.j(c,new A.iS([h,e,p.$1(m+".layer_output_norm"),k,i,q,l,j]));++n}},
glS(){var s=this.r
s===$&&A.k()
return s},
bq(a){return new A.M(this.ke(t.L.a(a)),t.y7)},
ke(a){var s=this
return function(){var r=a
var q=0,p=2,o=[],n,m,l,k,j,i,h,g,f,e,d,c,b,a0,a1,a2,a3,a4,a5,a6
return function $async$bq(a7,a8,a9){if(a8===1){o.push(a9)
q=p}for(;;)A:switch(q){case 0:a5=r.length
a6=s.a
a6===$&&A.k()
n=a5*a6
m=new Float32Array(n)
l=new Float32Array(a6)
k=new Float32Array(a6)
for(j=A.Z(r,0,t.S),i=J.x(j.a),h=j.b,j=new A.y(i,h,A.j(j).h("y<1>"));j.k();){g=j.c
g=g>=0?new A.m(h+g,i.gn()):A.l(A.E())
f=g.a
e=s.d
e===$&&A.k()
e.c9(g.b,l)
g=s.e
g===$&&A.k()
g.c9(f,k)
for(g=s.f,d=0;d<a6;++d){e=f*a6+d
c=l[d]
b=k[d]
g===$&&A.k()
if(!(d<g.length)){A.a(g,d)
q=1
break A}a0=g[d]
if(!(e>=0&&e<n)){A.a(m,e)
q=1
break A}m[e]=c+b+a0}}m=s.lT(m,a5)
a6=s.w,n=a6.length,j=s.b,a1=0
case 3:if(!(a1<a6.length)){q=5
break}a2=a6[a1]
q=6
return a7.b=null,1
case 6:i=a2.a
a3=s.la(i[5].$2(m,a5),i[3].$2(m,a5),i[7].$2(m,a5),a5)
m=i[0].bQ(0,m,i[4].$2(a3,a5),a5)
a4=A.yo(j,i[6],i[1],B.bB,m,a5)
m=i[2].bQ(0,m,a4,a5)
case 4:a6.length===n||(0,A.o)(a6),++a1
q=3
break
case 5:q=7
return a7.b=m,1
case 7:case 1:return 0
case 2:return a7.c=o.at(-1),3}}}},
la(a1,a2,a3,a4){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0=t.B
a0.a(a1)
a0.a(a2)
a0.a(a3)
a0=this.a
a0===$&&A.k()
s=this.c
s===$&&A.k()
r=B.c.aG(a0,s)
q=(r+3&4294967292)>>>0
p=q/4|0
o=s*q
n=new Float32Array(a4*o)
m=A.mU(a1,r,q)
l=A.mU(a2,r,q)
k=A.mU(a3,r,q)
if(q===r&&this.b.nN(a1,a2,a3,a4,s,q,n))return n
j=1/Math.sqrt(r)
i=new Float64Array(a4)
for(h=0;h<s;++h)for(a0=h*q,g=0;g<a4;++g){f=B.c.I(g*o+a0,4)
for(e=-1/0,d=0;d<a4;++d){c=A.yl(m,f,l,B.c.I(d*o+a0,4),p)*j
if(!(d<a4))return A.a(i,d)
i[d]=c
if(c>e)e=c}for(b=0,d=0;d<a4;++d){a=Math.exp(i[d]-e)
if(!(d<a4))return A.a(i,d)
i[d]=a
b+=a}for(d=0;d<a4;++d)A.Be(n,f,k,B.c.I(d*o+a0,4),i[d]/b,p)}return A.mU(n,q,r)},
lT(a,b){return this.glS().$2(a,b)}}
A.mX.prototype={
$1(a){return A.q(this.a.d.i(0,"bert."+a))},
$S:10}
A.mW.prototype={
$1(a){return A.z1(this.a,a,this.b)},
$S:47}
A.mV.prototype={
$1(a){var s=this.a,r=s.a
r===$&&A.k()
return A.z0(this.b,a,r,s.b)},
$S:46}
A.vD.prototype={
$1(a){var s=A.dY(this.a.i(0,a))
return s==null?A.l(A.O("The model does not say its "+a,null,null)):s},
$S:10}
A.vB.prototype={
$2(a,b){A.n(a)
B.a.m(this.a,A.q(b),a)
return a},
$S:48}
A.vC.prototype={
$2(a,b){var s
A.q(a)
s=t.r3.a(b).a
return a+((A.ja(s[4],s[2])+31&4294967264)>>>0)},
$S:134}
A.uq.prototype={
$0(){var s,r,q,p,o,n,m
for(s=this.b,r=this.a,q=s.length,p=0,o=1;;){n=r.a++
if(!(n<q))return A.a(s,n)
m=s[n]
p+=(m&127)*o
if(m<128)return p
o*=128}},
$S:4}
A.vz.prototype={
$1(a){var s=A.dY(this.a.i(0,a))
return s==null?A.l(A.O("The model does not say its "+a,null,null)):s},
$S:10}
A.vx.prototype={
$2(a,b){var s=t.r3
s.a(a)
s.a(b)
return B.c.aj(a.a[0],b.a[0])},
$S:135}
A.vy.prototype={
$1(a){return B.b.J(t.r3.a(a).a[1],"blk.")},
$S:136}
A.vA.prototype={
$2(a,b){var s,r
t.L.a(a)
if(b===8){s=J.ae(a)
r=s.gE(a)
s=s.gD(a)
if(typeof s!=="number")return s.a5()
s=A.d([r,(s+31&4294967264)>>>0],t.t)}else s=a
return s},
$S:137}
A.tk.prototype={
cR(){var s=0,r=A.a5(t.H),q=this,p,o
var $async$cR=A.a0(function(a,b){if(a===1)return A.a2(b,r)
for(;;)switch(s){case 0:o=q.a
s=2
return A.C(o.k(),$async$cR)
case 2:if(!b)throw A.e(B.cB)
p=o.gn()
q.b=t.p.b(p)?p:new Uint8Array(A.ak(p))
q.c=0
return A.a3(null,r)}})
return A.a4($async$cR,r)},
aJ(a,b){var s=0,r=A.a5(t.p),q,p=this,o,n,m,l,k,j
var $async$aJ=A.a0(function(c,d){if(c===1)return A.a2(d,r)
for(;;)switch(s){case 0:j=new Uint8Array(b)
o=0
case 3:if(!(o<b)){s=5
break}s=p.c===p.b.length?6:7
break
case 6:s=8
return A.C(p.cR(),$async$aJ)
case 8:case 7:n=p.b
m=p.c
l=Math.min(b-o,n.length-m)
k=o+l
B.d.N(j,o,k,n,m)
p.c+=l
case 4:o=k
s=3
break
case 5:p.d+=b
q=j
s=1
break
case 1:return A.a3(q,r)}})
return A.a4($async$aJ,r)},
du(a){var s=0,r=A.a5(t.H),q=this,p,o,n,m
var $async$du=A.a0(function(b,c){if(b===1)return A.a2(c,r)
for(;;)switch(s){case 0:case 2:if(!(q.d<a)){s=3
break}s=q.c===q.b.length?4:5
break
case 4:s=6
return A.C(q.cR(),$async$du)
case 6:case 5:p=q.d
o=q.b
n=q.c
m=Math.min(a-p,o.length-n)
q.c=n+m
q.d=p+m
s=2
break
case 3:return A.a3(null,r)}})
return A.a4($async$du,r)}}
A.uV.prototype={
$2(a,b){A.n(a)
B.a.m(this.a,A.q(b),a)
return a},
$S:53}
A.uW.prototype={
$1(a){return t.f.a(a).i(0,"type")},
$S:138}
A.uX.prototype={
$1(a){return!J.H(t.f.a(a).i(0,"type"),"Replace")},
$S:139}
A.uY.prototype={
$1(a){var s,r,q,p,o,n,m="Regex",l="String"
A:{s=t.G.b(a)
r=!1
if(s){q=a.i(0,m)
if(q==null)p=a.S(m)
else p=!0
if(p)r=typeof q=="string"}else q=null
if(r){o=A.n(s?q:a.i(0,m))
r=o
break A}r=!1
if(s){n=a.i(0,l)
if(n==null)p=a.S(l)
else p=!0
if(p)r=typeof n=="string"}else n=null
if(r){r=A.yw(A.n(s?n:a.i(0,l)))
break A}r=A.l(B.ay)}return r},
$S:140}
A.ng.prototype={
kx(a6){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3=this,a4=a3.a,a5=a4.length
if(a5<24||B.bR.oh(B.d.a8(a4,0,4),!0)!=="GGUF")throw A.e(B.cr)
s=a3.cV()
if(s!==3)throw A.e(A.O("GGUF version "+s+" is not supported",null,null))
r=a3.cW()
q=a3.cW()
for(p=a3.d,o=a3.b,n=0;n<q;++n)p.m(0,a3.f6(),a3.iw(o.getUint32((a3.c+=4)-4,!0)))
m=A.d([],t.bD)
for(l=t.t,n=0;n<r;++n){k=a3.f6()
j=A.d([],l)
for(i=o.getUint32((a3.c+=4)-4,!0);i>0;--i){h=o.getUint32((a3.c+=4)-4,!0)
j.push(o.getUint32((a3.c+=4)-4,!0)*4294967296+h)}g=o.getUint32((a3.c+=4)-4,!0)
h=o.getUint32((a3.c+=4)-4,!0)
B.a.j(m,new A.eG([k,j,g,o.getUint32((a3.c+=4)-4,!0)*4294967296+h]))}f=A.dY(p.i(0,"general.alignment"))
if(f==null)f=32
e=B.c.aG(a3.c+f-1,f)*f
for(p=m.length,o=a3.e,l=t.S,d=0;d<m.length;m.length===p||(0,A.o)(m),++d){j=m[d].a
k=j[0]
c=j[1]
b=j[2]
a=j[3]
j=J.ae(c)
a0=j.gE(c)
a1=j.a9(c,1).ap(0,1,new A.ni(),l)
j=e+a
a2=new A.em(a4,A.aN(a4,0,null),j,a1,a0,b,$)
a2.kG(a4,j,a1,a0,b)
g=a2.r
g===$&&A.k()
if(j+g*a1>a5)throw A.e(B.cE)
o.m(0,k,a2)}},
cV(){return this.b.getUint32((this.c+=4)-4,!0)},
cW(){var s=this.cV()
return this.cV()*4294967296+s},
f6(){var s=this.cW(),r=this.c+=s
return B.j.a3(A.aj(this.a,r-s,r))},
iw(a){var s,r=this
A:{if(0===a){s=r.b.getUint8(r.c++)
break A}if(1===a){s=r.b.getInt8(r.c++)
break A}if(2===a){s=r.b.getUint16((r.c+=2)-2,!0)
break A}if(3===a){s=r.b.getInt16((r.c+=2)-2,!0)
break A}if(4===a){s=r.cV()
break A}if(5===a){s=r.b.getInt32((r.c+=4)-4,!0)
break A}if(6===a){s=r.b.getFloat32((r.c+=4)-4,!0)
break A}if(7===a){s=r.b.getUint8(r.c++)!==0
break A}if(8===a){s=r.f6()
break A}if(9===a){s=r.l8()
break A}if(10===a||11===a){s=r.cW()
break A}if(12===a){s=r.b.getFloat64((r.c+=8)-8,!0)
break A}s=A.l(A.O("Unknown GGUF value type "+a,null,null))}return s},
l8(){var s,r,q=this,p=q.cV(),o=q.cW()
if(p===0){s=q.c+=o
return A.aj(q.a,s-o,s)}s=A.d([],t.tl)
for(r=0;r<o;++r)s.push(q.iw(p))
return s}}
A.ni.prototype={
$2(a,b){return A.q(a)*A.q(b)},
$S:9}
A.em.prototype={
kG(a,b,c,d,e){var s,r=this,q=r.f
A:{if(0===q){s=r.e*4
break A}if(1===q){s=r.e*2
break A}if(8===q&&B.c.B(r.e,32)===0){s=B.c.I(r.e,32)*34
break A}s=A.l(A.O("Unsupported number format "+q+" in the model",null,null))}r.r!==$&&A.G()
r.r=s},
c9(a,a0){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c=this,b=c.r
b===$&&A.k()
s=c.c+a*b
switch(c.f){case 0:for(b=c.e,r=c.b,q=0;q<b;++q){p=r.getFloat32(s+q*4,!0)
a0.$flags&2&&A.f(a0)
if(!(q<a0.length))return A.a(a0,q)
a0[q]=p}break
case 1:for(b=c.e,r=c.b,q=0;q<b;++q){p=$.yG()
o=r.getUint16(s+q*2,!0)
if(!(o<p.length))return A.a(p,o)
o=p[o]
a0.$flags&2&&A.f(a0)
if(!(q<a0.length))return A.a(a0,q)
a0[q]=o}break
default:n=c.w
if(n===$){b=c.a
m=b.BYTES_PER_ELEMENT
l=A.bc(0,null,B.c.aG(b.byteLength,m))
k=J.D5(B.d.gA(b),b.byteOffset+0*m,l*m)
c.w!==$&&A.bp()
c.w=k
n=k}for(b=c.e,r=n.length,p=c.b,q=0;q<b;q+=32){o=$.yG()
j=p.getUint16(s,!0)
if(!(j<o.length))return A.a(o,j)
i=o[j]
s+=2
o=a0.$flags|0
h=0
for(;;){if(!(h<32&&q+h<b))break
j=q+h
g=s+h
if(!(g>=0&&g<r))return A.a(n,g)
f=n[g]
o&2&&A.f(a0)
e=a0.length
if(!(j<e))return A.a(a0,j)
a0[j]=f*i
f=j+1
d=g+1
if(!(d<r))return A.a(n,d)
d=n[d]
if(!(f<e))return A.a(a0,f)
a0[f]=d*i
d=j+2
f=g+2
if(!(f<r))return A.a(n,f)
f=n[f]
if(!(d<e))return A.a(a0,d)
a0[d]=f*i
j+=3
g+=3
if(!(g<r))return A.a(n,g)
g=n[g]
if(!(j<e))return A.a(a0,j)
a0[j]=g*i
h+=4}s+=32}}},
aF(a){var s,r,q=this.d,p=this.e,o=new Float32Array(q*p)
for(s=0;s<q;s=r){r=s+1
this.c9(s,A.bT(o,s*p,r*p))}return o}}
A.ux.prototype={
$0(){var s,r,q,p,o,n=new Float32Array(65536)
for(s=0;s<65536;++s){r=(s&32768)===0?1:-1
q=s>>>10&31
p=s&1023
switch(q){case 0:o=p*5960464477539063e-23
break
case 31:o=p===0?1/0:0/0
break
default:o=(1024+p)*A.Ha(q-25)
break}if(!(s<65536))return A.a(n,s)
n[s]=r*o}return n},
$S:141}
A.hg.prototype={
ag(a){var s,r
A.q(a)
s=new Uint8Array(4)
r=J.N(B.d.gA(s))
r.$flags&2&&A.f(r,11)
r.setUint32(0,a,!0)
return this.a.j(0,t.L.a(s))},
j1(a){var s,r
A.bm(a)
s=new Uint8Array(4)
r=J.N(B.d.gA(s))
r.$flags&2&&A.f(r,12)
r.setFloat32(0,a,!0)
return this.a.j(0,t.L.a(s))},
dk(a){var s=4294967296
A.q(a)
this.ag(B.c.B(a,s))
this.ag(B.c.I(a,s))},
b2(a){var s=B.l.M(A.n(a))
this.dk(s.length)
this.a.j(0,t.L.a(s))},
a2(a,b){++this.b
this.b2(a)
this.ag(b)},
qg(a,b){this.a2(a,7)
this.a.j(0,t.L.a(A.d([1],t.t)))},
e8(a,b,c,d,e){e.h("h<0>").a(c)
e.h("~(0)").a(d)
this.a2(a,9)
this.ag(b)
this.dk(c.length)
B.a.a_(c,d)},
j6(a){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e=this,d=4294967296
t.AF.a(a)
s=e.a
r=s.bt()
q=t.L
s.j(0,q.a(B.a2.M("GGUF")))
e.ag(3)
e.dk(a.length)
e.dk(e.b)
s.j(0,q.a(r))
for(p=a.length,o=e.gq4(),n=0,m=0;m<a.length;a.length===p||(0,A.o)(a),++m){l=a[m]
k=B.l.M(l.a)
j=k.length
i=B.c.B(j,d)
h=new Uint8Array(4)
g=J.N(B.d.gA(h))
g.$flags&2&&A.f(g,11)
g.setUint32(0,i,!0)
s.j(0,q.a(h))
i=new Uint8Array(4)
h=J.N(B.d.gA(i))
h.$flags&2&&A.f(h,11)
h.setUint32(0,j/4294967296|0,!0)
s.j(0,q.a(i))
s.j(0,q.a(k))
i=l.b
j=J.X(i)
h=j.gl(i)
g=new Uint8Array(4)
f=J.N(B.d.gA(g))
f.$flags&2&&A.f(f,11)
f.setUint32(0,h,!0)
s.j(0,q.a(g))
j.gec(i).a_(0,o)
j=l.c
h=new Uint8Array(4)
g=J.N(B.d.gA(h))
g.$flags&2&&A.f(g,11)
g.setUint32(0,j,!0)
s.j(0,q.a(h))
h=B.c.B(n,d)
g=new Uint8Array(4)
f=J.N(B.d.gA(g))
f.$flags&2&&A.f(f,11)
f.setUint32(0,h,!0)
s.j(0,q.a(g))
g=B.c.I(n,d)
h=new Uint8Array(4)
f=J.N(B.d.gA(h))
f.$flags&2&&A.f(f,11)
f.setUint32(0,g,!0)
s.j(0,q.a(h))
n+=(A.ja(j,i)+31&4294967264)>>>0}p=s.gl(s)
o=s.gl(s)
s.j(0,q.a(new Uint8Array(((p+31&4294967264)>>>0)-o)))
return s.bt()}}
A.wY.prototype={
$2(a,b){return A.q(a)*A.q(b)},
$S:9}
A.bG.prototype={
gpq(){var s,r,q,p,o,n=t.N
n=A.ht(this.c,n,n)
s=this.f
s=(s==null?B.B:s).gar()
s=s.gu(s)
while(s.k()){r=s.gn()
n.m(0,r.a+"[suffix]",r.b)}s=A.d([],t.s)
r=A.j(n).h("b2<1>")
r=A.T(new A.b2(n,r),r.h("i.E"))
B.a.bu(r)
q=r.length
p=0
for(;p<r.length;r.length===q||(0,A.o)(r),++p){o=r[p]
s.push(o+"="+A.B(n.i(0,o)))}return B.a.T(s,"|")}}
A.nj.prototype={
ky(a){var s,r,q,p,o,n,m,l,k,j,i,h,g=this,f=a.e
if(!f.S("syntax.query.weight"))throw A.e(B.cy)
s=g.a
r=s.a
r===$&&A.k()
q=new A.nA(a,r)
p=t.pg
o=p.a(q.$1("syntax.query"))
g.c!==$&&A.G()
g.c=o
o=p.a(q.$1("syntax.key"))
g.d!==$&&A.G()
g.d=o
o=p.a(q.$2("syntax.cls",2*r))
g.e!==$&&A.G()
g.e=o
o=A.cI(a,"prefix.prefix_class_embeddings.weight",null)
g.at!==$&&A.G()
g.at=o
o=p.a(q.$2("prefix.transform",r+8*o.e))
g.f!==$&&A.G()
g.f=o
o=t.tt
n=A.d([],o)
for(m=0;m<8;++m)n.push(q.$1("prefix.classifiers."+m))
l=t.nC
l.a(n)
g.y!==$&&A.G()
g.y=n
n=p.a(q.$1("morph.prefix_cls"))
g.r!==$&&A.G()
g.r=n
n=p.a(q.$1("morph.pos_cls"))
g.w!==$&&A.G()
g.w=n
n=p.a(q.$1("morph.suffix_cls"))
g.x!==$&&A.G()
g.x=n
n=A.d([],o)
for(m=0;m<4;++m)n.push(q.$1("morph.features_cls."+m))
l.a(n)
g.z!==$&&A.G()
g.z=n
o=A.d([],o)
for(m=0;m<4;++m)o.push(q.$1("morph.suffix_features_cls."+m))
l.a(o)
g.Q!==$&&A.G()
g.Q=o
if(f.S("classifier.weight"))g.as=q.$1("classifier")
f=p.a(q.$1("cls.predictions.transform.dense"))
g.ax!==$&&A.G()
g.ax=f
f=A.z1(a,"cls.predictions.transform.LayerNorm",A.eL(a.d.i(0,"bert.attention.layer_norm_epsilon")))
g.ay!==$&&A.G()
g.ay=f
k=A.cI(a,"token_embd.weight",r)
j=A.cI(a,"cls.predictions.bias",null).aF(0)
for(f=k.d,r=g.ch,s=s.b,m=0;m<f;m=i){i=m+8192
h=Math.min(f,i)
p=A.zv(k,null,m,h)
o=A.bT(j,m,h)
n=new A.bk(p,o)
n.ep(p,o,s)
B.a.j(r,n)}},
gn2(){var s=this.c
s===$&&A.k()
return s},
gmj(){var s=this.d
s===$&&A.k()
return s},
gnf(){var s=this.e
s===$&&A.k()
return s},
gn_(){var s=this.f
s===$&&A.k()
return s},
gmY(){var s=this.r
s===$&&A.k()
return s},
gmV(){var s=this.w
s===$&&A.k()
return s},
gnx(){var s=this.x
s===$&&A.k()
return s},
gms(){var s=this.ax
s===$&&A.k()
return s},
gmq(){var s=this.ay
s===$&&A.k()
return s},
bq(a){return new A.M(this.kf(t.a.a(a)),t.hv)},
kf(a){var s=this
return function(){var r=a
var q=0,p=1,o=[],n,m,l,k,j,i
return function $async$bq(b,c,d){if(c===1){o.push(d)
q=p}for(;;)switch(q){case 0:i=A.d([],t.uC)
n=s.i4(r),m=n.$ti,n=new A.W(n.a(),m.h("W<1>")),m=m.c,l=t.sy
case 2:if(!n.k()){q=3
break}k=n.b
if(k==null)k=m.a(k)
if(k.b.length===0){k=k.a
j=A.J(k)
j=A.d([new A.ai(k,j.h("bG(1)").a(A.IO()),j.h("ai<1,bG>"))],l)
k=j}else k=s.hK(k,i.length)
k=J.x(k)
case 4:if(!k.k()){q=5
break}j=k.gn()
q=j==null?6:8
break
case 6:q=9
return b.b=null,1
case 9:q=7
break
case 8:B.a.F(i,j)
case 7:q=4
break
case 5:q=2
break
case 3:q=10
return b.b=i,1
case 10:return 0
case 1:return b.c=o.at(-1),3}}}},
i4(a){return new A.M(this.mT(t.a.a(a)),t.gq)},
mT(a){var s=this
return function(){var r=a
var q=0,p=2,o=[],n,m,l,k,j,i,h,g,f,e,d,c,b,a0,a1,a2,a3,a4,a5,a6,a7,a8
return function $async$i4(a9,b0,b1){if(b0===1){o.push(b1)
q=p}for(;;)A:switch(q){case 0:a8=s.a.e
a8===$&&A.k()
n=a8.d-2
m=new A.as("")
a8=t.t
l=A.d([],a8)
for(k=r.length,j=s.b,i=0;i<r.length;r.length===k||(0,A.o)(r),++i){h=B.b.Z(j.fq(r[i]))
B.a.j(l,(m.a+=h).length)
m.a+=" "}k=A.d([],t.dP)
for(h=r.length,g=t.wv,i=0;f=r.length,i<f;r.length===h||(0,A.o)(r),++i)k.push(A.d([],g))
e=new Int32Array(f)
for(h=m.p(0),h=j.x.am(0,h),h=new A.b_(h.a,h.b,h.c),d=t.F,c=0;h.k();){b=h.d
a0=(b==null?d.a(b):b).b
a1=a0.index
a2=l.length
for(;;){if(!(c>=0&&c<a2)){A.a(l,c)
q=1
break A}if(!(a1>=l[c]))break;++c}if(0>=a0.length){A.a(a0,0)
q=1
break A}a0=a0[0]
a1=a0
a1.toString
a0=a0
a0.toString
a0=j.fv(a0)
if(!(c<f)){A.a(e,c)
q=1
break A}if(e[c]+a0.length>n)continue
if(!(c<k.length)){A.a(k,c)
q=1
break A}B.a.j(k[c],new A.eK(a1,a0))
a1=e[c]
a0=a0.length
if(!(c<f)){A.a(e,c)
q=1
break A}e[c]=a1+a0}a3=0
case 3:if(!(j=r.length,a3<j)){q=5
break}a4=a3
a5=0
for(;;){h=a4<j
if(h){if(!(a4>=0&&a4<f)){A.a(e,a4)
q=1
break A}d=a5+e[a4]<=n}else d=!1
if(!d)break
a6=a4+1
if(!(a4>=0&&a4<f)){A.a(e,a4)
q=1
break A}a5+=e[a4]
a4=a6}if(h){a7=B.a.pm(r,$.C3().gpg(),a4-1)
if(a7>B.c.I(a3+a4,2))a4=a7+1}j=B.a.a8(r,a3,a4)
h=B.a.a8(k,a3,a4)
d=new A.lD(j,A.d([],g),A.d([],a8),A.d([0],a8))
d.kX(j,h)
q=6
return a9.b=d,1
case 6:case 4:a3=a4
q=3
break
case 5:case 1:return 0
case 2:return a9.c=o.at(-1),3}}}},
hK(a,b){return new A.M(this.n4(a,b),t.u_)},
n4(a,b){var s=this
return function(){var r=a,q=b
var p=0,o=2,n=[],m,l,k,j,i,h,g,f,e,d,c,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8,b9,c0,c1,c2,c3,c4,c5,c6,c7
return function $async$hK(c8,c9,d0){if(c9===1){n.push(d0)
p=o}for(;;)A:switch(p){case 0:c5=r.b
c6=s.a
c7=c6.a
c7===$&&A.k()
m=s.b
l=t.t
k=A.d([m.b],l)
for(j=c5.length,i=0;i<c5.length;c5.length===j||(0,A.o)(c5),++i)B.a.F(k,c5[i].b)
k.push(m.c)
h=k.length
g=A.lr()
c6=c6.bq(k),m=c6.$ti,c6=new A.W(c6.a(),m.h("W<1>")),m=m.c
case 3:if(!c6.k()){p=4
break}k=c6.b
if(k==null)k=m.a(k)
if(k!=null)g.b=k
p=5
return c8.b=null,1
case 5:p=3
break
case 4:f=c5.length
e=new Int32Array(f)
d=new Int32Array(h)
c6=f
c=0
a0=1
while(c<f){if(!(c<f)){A.a(e,c)
p=1
break A}e[c]=a0
if(!(c<c6)){A.a(c5,c)
p=1
break A}B.C.R(d,a0,a0+c5[c].b.length,c)
a1=c+1
c6=c5.length
if(!(c<c6)){A.a(c5,c)
p=1
break A}a0+=c5[c].b.length
c=a1}a2=new Float32Array(f*c7)
for(c=0;c<f;c=a1){a1=c+1
c6=g.b
if(c6===g)A.l(A.jX(""))
B.h.N(a2,c*c7,a1*c7,c6,e[c]*c7)}a3=A.DK(s.m9(g.ic(),h),h)
a4=new Float32Array(f*2*c7)
for(c6=a3.length,m=2*c7,c=0;c<f;++c){a0=c*2*c7
k=e[c]
if(!(k>=0&&k<c6)){A.a(a3,k)
p=1
break A}k=a3[k]
j=a0+c7
B.h.N(a4,a0,j,a2,c*c7)
a5=g.b
if(a5===g)A.l(A.jX(""))
B.h.N(a4,j,a0+m,a5,k*c7)}a6=A.f5(s.ng(a4,f),f)
a7=s.mX(c5,a2)
a8=s.mZ(a2,f)
a9=A.f5(s.mW(a2,f),f)
b0=A.f5(s.ny(a2,f),f)
c6=t.pJ
m=A.d([],c6)
k=s.z
k===$&&A.k()
j=k.length
i=0
for(;i<k.length;k.length===j||(0,A.o)(k),++i)m.push(A.f5(k[i].$2(a2,f),f))
c6=A.d([],c6)
k=s.Q
k===$&&A.k()
j=k.length
i=0
for(;i<k.length;k.length===j||(0,A.o)(k),++i)c6.push(A.f5(k[i].$2(a2,f),f))
k=s.as
b1=k==null?null:A.f5(k.$2(a2,f),f)
p=6
return c8.b=null,1
case 6:l=A.d([],l)
for(c=0;c<f;++c){k=$.yA()
if(!(c<c5.length)){A.a(c5,c)
p=1
break A}j=c5[c]
if(k.b.test(j.a))l.push(c)}k=l.length
b2=new Float32Array(k*c7)
for(k=t.S,j=A.Z(l,0,k),a5=J.x(j.a),b3=j.b,j=new A.y(a5,b3,A.j(j).h("y<1>"));j.k();){b4=j.c
b4=b4>=0?new A.m(b3+b4,a5.gn()):A.l(A.E())
b5=b4.a
B.h.N(b2,b5*c7,(b5+1)*c7,a2,b4.b*c7)}c7=t.a
b6=A.w(k,c7)
j=s.hU(b2,l.length),a5=j.$ti,j=new A.W(j.a(),a5.h("W<1>")),a5=a5.c
case 7:if(!j.k()){p=8
break}b3=j.b
if(b3==null)b3=a5.a(b3)
p=b3==null?9:11
break
case 9:p=12
return c8.b=null,1
case 12:p=10
break
case 11:b7=A.k4(null,null,k,c7)
A.DY(b7,l,b3)
b6.F(0,b7)
case 10:p=7
break
case 8:b8=new A.nw(a3,e,d)
b9=new A.nv()
c0=r.c
c7=A.d([],t.uC)
for(l=A.Z(r.a,0,t.N),k=J.x(l.a),j=l.b,l=new A.y(k,j,A.j(l).h("y<1>")),a5=r.d;l.k();){b3={}
b4=l.c
b4=b4>=0?new A.m(j+b4,k.gn()):A.l(A.E())
b3.a=null
c1=b4.a
b3.a=c1
c2=a5.length
if(!(c1>=0&&c1<c2)){A.a(a5,c1)
p=1
break A}c3=a5[c1]
c4=c1+1
if(!(c4<c2)){A.a(a5,c4)
p=1
break A}if(c3===a5[c4])c7.push(A.ze(b4.b))
else c7.push(new A.nu(b3,r,b8,c0,c5,a8,a7,a9,b6,b9,m,b0,c6,q,a6,b1).$0())}p=13
return c8.b=c7,1
case 13:case 1:return 0
case 2:return c8.c=n.at(-1),3}}}},
m9(a,b){var s,r=this.n3(a,b),q=this.mk(a,b),p=B.c.aG(r.length,b),o=1/Math.sqrt(p),n=A.d([],t.oI)
for(s=0;s<b;++s)n.push(new A.nx(b,p,r,s,q,o).$0())
return n},
mX(a7,a8){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6=this
t.z0.a(a7)
s=a7.length
r=a6.a.a
r===$&&A.k()
q=a6.at
q===$&&A.k()
p=q.e
o=r+8*p
n=new Float32Array(s*o)
m=q.aF(0)
for(q=t.a7,l=A.Z(a7,0,q),k=J.x(l.a),j=l.b,l=new A.y(k,j,A.j(l).h("y<1>")),i=a6.b,h=i.a,g=t.S,i=i.d;l.k();){f=l.c
f=f>=0?new A.m(j+f,k.gn()):A.l(A.E())
e=f.a
d=f.b
c=A.aR(g)
f=d.b
if(h.i(0,B.a.gE(f)).length>1&&B.a.gE(f)!==i){f=A.no(d.a,!1)
b=f.$ti
c.F(0,A.bV(f,b.h("b(i.E)").a(new A.nm()),b.h("i.E"),g))}f=e*o
b=f+r
B.h.N(n,f,b,a8,e*r)
for(a=0;a<8;++a){a0=c.q(0,a)?a:8
a1=b+a*p
B.h.N(n,a1,a1+p,m,a0*p)}}a2=a6.n0(n,s)
for(r=a2.length,a3=0;a3<r;++a3){a4=Math.exp(-2*Math.abs(a2[a3]))
l=J.Dd(a2[a3])
a2.$flags&2&&A.f(a2)
a2[a3]=(1-a4)/(1+a4)*l}r=A.d([],t.pJ)
l=a6.y
l===$&&A.k()
k=l.length
a5=0
for(;a5<l.length;l.length===k||(0,A.o)(l),++a5)r.push(A.f5(l[a5].$2(a2,s),s))
l=A.d([],t.t)
for(q=A.Z(a7,0,q),k=J.x(q.a),j=q.b,q=new A.y(k,j,A.j(q).h("y<1>"));q.k();){h={}
g=q.c
g=g>=0?new A.m(j+g,k.gn()):A.l(A.E())
h.a=null
h.a=g.a
d=g.b
l.push(B.a.gE(d.b)===i?0:A.DI(d.a,new A.nn(h,r)))}return l},
hU(a,b){return new A.M(this.mv(a,b),t.ui)},
mv(a,b){var s=this
return function(){var r=a,q=b
var p=0,o=2,n=[],m,l,k,j,i,h,g,f,e,d,c,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3
return function $async$hU(b4,b5,b6){if(b5===1){n.push(b6)
p=o}for(;;)A:switch(p){case 0:b3=s.mr(A.Bt(s.mt(r,q)),q)
if(q===0){p=1
break}m=J.eh(q,t.L)
for(l=t.S,k=0;k<q;++k)m[k]=A.af(3,-1,!1,l)
j=J.eh(q,t.cE)
for(i=0;i<q;++i){l=new Float64Array(3)
B.H.R(l,0,3,-1/0)
j[i]=l}l=A.Z(s.ch,0,t.pg),h=J.x(l.a),g=l.b,l=new A.y(h,g,A.j(l).h("y<1>"))
case 3:if(!l.k()){p=4
break}f=l.c
f=f>=0?new A.m(g+f,h.gn()):A.l(A.E())
e=f.b
d=e.$2(b3,q)
c=e.a.d
for(f=f.a*8192,a0=d.length,a1=0;a1<q;++a1){if(!(a1<j.length)){A.a(j,a1)
p=1
break A}a2=j[a1]
if(!(a1<m.length)){A.a(m,a1)
p=1
break A}a3=m[a1]
a4=a2[2]
for(a5=a1*c,a6=a2.$flags|0,a7=0;a7<c;++a7,++a5){if(!(a5>=0&&a5<a0)){A.a(d,a5)
p=1
break A}a8=d[a5]
if(a8<=a4)continue
a9=2
for(;;){if(!(a9>0&&a8>a2[a9-1]))break
b0=a9-1
if(!(b0>=0)){A.a(a2,b0)
p=1
break A}b1=a2[b0]
a6&2&&A.f(a2)
if(!(a9>=0)){A.a(a2,a9)
p=1
break A}a2[a9]=b1
a3[a9]=a3[b0]
a9=b0}a2.$flags&2&&A.f(a2)
if(!(a9>=0&&a9<3)){A.a(a2,a9)
p=1
break A}a2[a9]=a8
B.a.m(a3,a9,f+a7)
a4=a2[2]}}p=5
return b4.b=null,1
case 5:p=3
break
case 4:l=A.d([],t.tZ)
for(h=m.length,g=s.b.a,f=t.s,b2=0;b2<m.length;m.length===h||(0,A.o)(m),++b2){a3=m[b2]
a0=A.d([],f)
for(a6=B.a.gu(a3);a6.k();){b1=a6.gn()
if(b1>=0)a0.push(g.i(0,b1))}l.push(a0)}p=6
return b4.b=l,1
case 6:case 1:return 0
case 2:return b4.c=n.at(-1),3}}}},
n3(a,b){return this.gn2().$2(a,b)},
mk(a,b){return this.gmj().$2(a,b)},
ng(a,b){return this.gnf().$2(a,b)},
n0(a,b){return this.gn_().$2(a,b)},
mZ(a,b){return this.gmY().$2(a,b)},
mW(a,b){return this.gmV().$2(a,b)},
ny(a,b){return this.gnx().$2(a,b)},
mt(a,b){return this.gms().$2(a,b)},
mr(a,b){return this.gmq().$2(a,b)}}
A.nA.prototype={
$2(a,b){var s=b==null?this.b:b
return A.z0(this.a,a,s,null)},
$1(a){return this.$2(a,null)},
$S:142}
A.nw.prototype={
$1(a){var s,r,q,p,o,n=this.a,m=this.b
if(!(a>=0&&a<m.length))return A.a(m,a)
m=m[a]
s=n.length
if(!(m>=0&&m<s))return A.a(n,m)
r=n[m]
m=this.c
q=m.length
for(;;){p=r===0
if(!p){if(!(r>=0&&r<q))return A.a(m,r)
o=m[r]===a}else o=!1
if(!o)break
if(!(r>=0&&r<s))return A.a(n,r)
r=n[r]}if(p)n=-1
else{if(!(r>=0&&r<q))return A.a(m,r)
n=m[r]}return n},
$S:2}
A.nv.prototype={
$2(a,b){var s,r,q,p,o,n,m
t.oT.a(a)
s=t.N
s=A.w(s,s)
for(r=A.Z(B.dG,0,t.ke),q=J.x(r.a),p=r.b,r=new A.y(q,p,A.j(r).h("y<1>"));r.k();){o=r.c
o=o>=0?new A.m(p+o,q.gn()):A.l(A.E())
n=o.a
m=o.b
if(!(n>=0&&n<a.length))return A.a(a,n)
o=a[n]
if(!(b>=0&&b<o.length))return A.a(o,b)
o=o[b]
if(o>0)s.m(0,m.a,J.al(m.b,o-1))}return s},
$S:179}
A.nu.prototype={
$0(){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6=this,a7=A.d([],t.t),a8=a6.b.d,a9=a6.a,b0=a9.a
if(!(b0>=0&&b0<a8.length))return A.a(a8,b0)
s=a8[b0]
for(;;){b0=a9.a+1
if(!(b0>=0&&b0<a8.length))return A.a(a8,b0)
if(!(s<a8[b0]))break
a7.push(s);++s}a8=a6.c
b0=a6.d
r=new A.a6(a7,t.CN.a(new A.nq(a9,a8,b0)),t.uc)
a9=a6.e
s=r.bB(0,new A.nr(a9),new A.ns(r,a7))
q=A.d([],t.Bc)
for(p=a7.length,o=a6.w,n=o.length,m=a6.r,l=t.N,k=a6.f,j=k.length,i=0,h=!1,g=0;g<a7.length;a7.length===p||(0,A.o)(a7),++g){f=a7[g]
if(!(f<a9.length))return A.a(a9,f)
e=a9[f].a
d=A.aR(l)
for(c=A.Z(B.e4,0,l),b=J.x(c.a),a=c.b,c=new A.y(b,a,A.j(c).h("y<1>")),a0=f*6;c.k();){a1=c.c
a1=a1>=0?new A.m(a+a1,b.gn()):A.l(A.E())
a2=a0+a1.a
if(!(a2>=0&&a2<j))return A.a(k,a2)
if(k[a2]>0.5)d.j(0,a1.b)}if(!(f<m.length))return A.a(m,f)
c=A.no(B.b.v(e,0,m[f]),!0)
b=c.$ti
c=new A.W(c.a(),b.h("W<1>"))
a=d.giQ(d)
b=b.c
a3=0
while(c.k()){a0=c.b
if(a0==null)a0=b.a(a0)
a1=B.em.i(0,a0)
a1.toString
B.a.j(q,new A.fH(B.a.bB(a1,a,new A.nt(a1)),a0))
a3+=a0.length}if(f===s){i=q.length
h=d.q(0,"DET")}d=B.b.L(e,a3)
if(!(f<n))return A.a(o,f)
c=o[f]
if(!(c>=0&&c<16))return A.a(B.V,c)
B.a.j(q,new A.fH(B.V[c],d))}a4=a8.$1(s)
if(!(s>=0&&s<a9.length))return A.a(a9,s)
a7=a9[s]
a8=a6.x.i(0,s)
if(a8==null)a8=B.t
a5=A.DH(a7.a,a8)
if(a5==null){if(!(i>=0&&i<q.length))return A.a(q,i)
a7=q[i].b}else a7=a5
if(!(s<n))return A.a(o,s)
o=o[s]
if(!(o>=0&&o<16))return A.a(B.V,o)
o=B.V[o]
n=a6.y
l=A.ht(n.$2(a6.z,s),l,l)
if(h)l.m(0,"Definite","Def")
a8=a6.Q
if(!(s<a8.length))return A.a(a8,s)
a8=a8[s]===0?null:n.$2(a6.as,s)
if(a4<0)a9=-1
else{if(a4>>>0!==a4||a4>=b0.length)return A.a(b0,a4)
a9=a6.at+b0[a4]}b0=a6.ax
if(!(s<b0.length))return A.a(b0,s)
b0=b0[s]
if(!(b0>=0&&b0<50))return A.a(B.aW,b0)
b0=B.aW[b0]
p=a6.ay
if(p!=null){if(!(s<p.length))return A.a(p,s)
n=p[s]===26}else n=!0
if(!n){if(!(s<p.length))return A.a(p,s)
p=p[s]
if(!(p>=0&&p<26))return A.a(B.e8,p)}return new A.bG(a7,o,l,a8,a9,b0)},
$S:144}
A.nq.prototype={
$1(a){var s,r
A.q(a)
s=this.b
r=s.$1(a)
if(typeof r!=="number")return r.bJ()
return r<0||B.a.i(this.c,s.$1(a))!==this.a.a},
$S:7}
A.nr.prototype={
$1(a){var s,r
A.q(a)
s=$.yA()
r=this.a
if(!(a>=0&&a<r.length))return A.a(r,a)
r=r[a]
return s.b.test(r.a)},
$S:7}
A.ns.prototype={
$0(){var s=A.eg(this.a,t.S)
return s==null?B.a.gE(this.b):s},
$S:4}
A.nt.prototype={
$0(){return B.a.gE(this.a)},
$S:145}
A.nx.prototype={
$0(){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d=this,c=d.a,b=new Float64Array(c)
for(s=d.f,r=d.b,q=d.c,p=d.d*r,o=q.length,n=d.e,m=n.length,l=-1/0,k=0;k<c;++k){for(j=k*r,i=0,h=0;h<r;++h){g=p+h
if(!(g<o))return A.a(q,g)
g=q[g]
f=j+h
if(!(f<m))return A.a(n,f)
i+=g*n[f]}if(!(k<c))return A.a(b,k)
b[k]=i*s
l=Math.max(l,b[k])}for(e=0,k=0;k<c;++k){s=Math.exp(b[k]-l)
if(!(k<c))return A.a(b,k)
b[k]=s
e+=s}for(k=0;k<c;++k){s=b[k]
if(!(k<c))return A.a(b,k)
b[k]=s/e}return b},
$S:69}
A.ny.prototype={
$1(a){return!this.a.q(0,A.q(a))},
$S:7}
A.nz.prototype={
$0(){return this.a.gD(0)},
$S:4}
A.nm.prototype={
$1(a){var s
A.n(a)
s=$.x4().i(0,a)
s.toString
return s},
$S:10}
A.nn.prototype={
$1(a){var s,r=this.b
if(!(a>=0&&a<r.length))return A.a(r,a)
r=r[a]
s=this.a.a
if(!(s>=0&&s<r.length))return A.a(r,s)
return r[s]===1},
$S:7}
A.np.prototype={
$1(a){return B.b.aa(this.b,A.n(a),this.a.a)},
$S:5}
A.nl.prototype={
$1(a){return!B.b.q("\u05d0\u05d4\u05d5\u05d9",A.n(a))},
$S:5}
A.nk.prototype={
$2(a,b){A.n(a)
return B.c.aj(A.n(b).length,a.length)},
$S:147}
A.eK.prototype={}
A.lD.prototype={
kX(a,b){var s,r,q,p,o,n,m,l,k,j,i
for(s=A.Z(b,0,t.z0),r=J.x(s.a),q=s.b,s=new A.y(r,q,A.j(s).h("y<1>")),p=this.d,o=this.b,n=this.c,m=t.t;s.k();){l=s.c
l=l>=0?new A.m(q+l,r.gn()):A.l(A.E())
k=l.a
j=l.b
B.a.F(o,j)
l=A.d([],m)
for(i=J.x(j);i.k();){i.gn()
l.push(k)}B.a.F(n,l)
B.a.j(p,o.length)}}}
A.h_.prototype={
b4(){return"Activation."+this.b}}
A.kl.prototype={
e9(a5,a6,a7){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2=this.a,a3=this.b,a4=this.c
for(s=a7.$flags|0,r=a5.length,q=a2.length,p=0;p<a3;p+=8)for(o=p*a4,n=0;n<a6;++n){m=n*a4
for(l=o,k=0,j=0,i=0,h=0,g=0,f=0,e=0,d=0,c=0;c<a4;++c){b=m+c
if(!(b>=0&&b<r))return A.a(a5,b)
a=a5[b]
if(!(l>=0&&l<q))return A.a(a2,l)
k+=a2[l]*a
b=l+1
if(!(b<q))return A.a(a2,b)
j+=a2[b]*a
b=l+2
if(!(b<q))return A.a(a2,b)
i+=a2[b]*a
b=l+3
if(!(b<q))return A.a(a2,b)
h+=a2[b]*a
b=l+4
if(!(b<q))return A.a(a2,b)
g+=a2[b]*a
b=l+5
if(!(b<q))return A.a(a2,b)
f+=a2[b]*a
b=l+6
if(!(b<q))return A.a(a2,b)
e+=a2[b]*a
b=l+7
if(!(b<q))return A.a(a2,b)
d+=a2[b]*a
l+=8}a0=n*a3+p
s&2&&A.f(a7)
b=a7.length
if(!(a0<b))return A.a(a7,a0)
a7[a0]=k
a1=a0+1
if(!(a1<b))return A.a(a7,a1)
a7[a1]=j
a1=a0+2
if(!(a1<b))return A.a(a7,a1)
a7[a1]=i
a1=a0+3
if(!(a1<b))return A.a(a7,a1)
a7[a1]=h
a1=a0+4
if(!(a1<b))return A.a(a7,a1)
a7[a1]=g
a1=a0+5
if(!(a1<b))return A.a(a7,a1)
a7[a1]=f
a1=a0+6
if(!(a1<b))return A.a(a7,a1)
a7[a1]=e
a1=a0+7
if(!(a1<b))return A.a(a7,a1)
a7[a1]=d}},
$ikE:1}
A.hq.prototype={
gbN(){var s,r,q=this.a
if(q===$){s=$.C6()
r=s==null?null:A.aa(A.aa(new v.G.WebAssembly.Instance(s)).exports)
this.a!==$&&A.bp()
q=this.a=r}return q},
jH(a,b,c){var s,r=this
if(r.gbN()==null)return new A.kl(a,b,c)
s=r.b
r.b=s+a.byteLength
B.h.a6(r.bg(s,a.length),0,a)
return new A.lS(r,s,b,c)},
oU(a,b,c,d){var s,r,q,p,o,n,m,l,k,j,i,h=this,g=h.gbN()
if(g==null)return null
s=B.c.I(c+31,32)
r=8*s*34
q=s*288
p=h.b
o=(b+7&4294967288)>>>0
n=o/8|0
m=p+n*q
h.b=m+o*4
for(l=a.length,k=0;k<n;++k){j=new Uint8Array(r)
i=k*r
B.d.a6(j,0,A.aj(a,i,Math.min(i+r,l)))
B.d.a6(J.cU(B.h.gA(h.bg(h.b,B.c.I(r,4))),h.b,r),0,j)
g.pack(h.b,s,p+k*q)}n=h.bg(m,o)
B.h.R(n,0,o,0)
B.h.a6(n,0,d)
return new A.fK(h,p,m,o,c,s)},
nN(a,b,c,d,e,f,g){var s,r,q,p=this.gbN(),o=a.length,n=this.b
if(p==null)return!1
s=4*o
r=this.bg(n,s+d+3)
B.h.a6(r,0,a)
B.h.a6(r,o,b)
B.h.a6(r,2*o,c)
q=new A.nZ(n,o)
A.yi(p,"attend",[q.$1(0),q.$1(1),q.$1(2),d,e,f,q.$1(3),q.$1(4)],t.H)
B.h.a6(g,0,A.bT(r,3*o,s))
return!0},
p9(a,b,c,d,e){var s,r,q,p,o,n,m,l=this
if(!(a instanceof A.fK)||!(b instanceof A.fK)||a.d!==b.f*32)return null
s=l.b
r=a.f
q=s+e*r*128
p=e*a.d
o=q+p*4
n=e*b.d
m=b.f
l.bg(s,B.c.I(o-s,4)+n+17*e*(r+m))
a.ib(d,e,s)
a.f4(s,e,q)
l.gbN().activate(q,p,c.a)
b.f4(q,e,o)
return new Float32Array(A.ak(l.bg(o,n)))},
k9(a){var s,r,q=this,p=q.gbN(),o=a.length,n=(o+3&4294967292)>>>0
if(p==null)return null
s=q.bg(q.b,n)
B.h.R(s,o,n,-1e9)
B.h.a6(s,0,a)
r=A.bm(p.share(q.b,n))
B.h.a6(a,0,A.bT(s,0,o))
return r},
bg(a,b){var s=A.aa(this.gbN().memory),r=t.rV,q=a+b*4-r.a(s.buffer).byteLength
if(q>0)A.q(s.grow(B.c.I(q+65536-1,65536)))
return A.zx(r.a(s.buffer),a,b)}}
A.nY.prototype={
$0(){var s,r
try{s=A.aa(new v.G.WebAssembly.Module(B.bT.M("AGFzbQEAAAABIQRgBn9/f39/fwBgA39/fwBgCH9/f39/f39/AGACf38BfQMKCQECAAAAAAEDAgQFAXABBAQFAwEAAQdEBwZtZW1vcnkCAARwYWNrAAAJbXVsdGlwbHk4AAEIbXVsdGlwbHkABQhhY3RpdmF0ZQAGBXNoYXJlAAcGYXR0ZW5kAAgJCQEAQQELAwIDBArZOwmbAgELfyABQQBKBEAgAUEibCEMIAJBIGohByAAQQJqIQgDQCAAIAlBImxqIQ0gByEKIAghC0EAIQUDQCANIAUgDGxqIgQsAAEiA0EIdEGABnEgBC0AAHIhBCADQYCAgIB4cSEGIAIgBUECdGogA0ECdkEfcSIDBH8gA0EXdCAEQQ10ciAGakGAgIDAA2oFIAYgBLNDAACAM5S8cgs2AgBBACEEIAohAwNAIAMgBCALaiIGLQAAOgAAIANBAWogBkEBai0AADoAACADQRBqIQMgBEECaiIEQSBHDQALIApBAmohCiALIAxqIQsgBUEBaiIFQQhHDQALIAdBoAJqIQcgCEEiaiEIIAJBoAJqIQIgCUEBaiIJIAFHDQALCwu9BgMLfwF7AX0gByADIAVsIgpBAnRqIQwgCkEASgRAIAwhCCAHIQkDQCAJ/QwAAAAAAAAAAAAAAAAAAAAAIAT9AAAA/eAB/esBIARBEGoiC/0AAAD94AH96wEgBEEgaiIN/QAAAP3gAf3rASAEQTBqIg79AAAA/eAB/esBIARBQGsiD/0AAAD94AH96wEgBEHQAGoiEP0AAAD94AH96wEgBEHgAGoiEf0AAAD94AH96wEgBEHwAGoiEv0AAAD94AH96wEiEyATIBP9DQgJCgsMDQ4PAAECAwQFBgf96wEiEyATIBP9DQQFBgcAAQIDDA0ODwgJCgv96wH9HwAiFEMAAP5ClTgCACAIQwAA/kIgFJVDAAAAACAUQwAAAABeG/0TIhMgBP0AAAD95gH9av34ASATIAv9AAAA/eYB/Wr9+AH9hQH9CwAAIAhBEGogEyAN/QAAAP3mAf1q/fgBIBMgDv0AAAD95gH9av34Af2FAf0LAAAgCEEgaiATIA/9AAAA/eYB/Wr9+AEgEyAQ/QAAAP3mAf1q/fgB/YUB/QsAACAIQTBqIBMgEf0AAAD95gH9av34ASATIBL9AAAA/eYB/Wr9+AH9hQH9CwAAIAhBQGshCCAJQQRqIQkgBEGAAWohBCAKQQFrIgoNAAsLAkAgAiAFbCIEQQBMDQACQCAEQQFrIgpBAnYiBEUEQEEAIQQMAQsgBEEBakH+////B3EhCUEAIQQgBiEIA0AgCCABIAQgAm9BAnRq/QAAAP0LAAAgCEEQaiABIARBBGogAm9BAnRq/QAAAP0LAAAgBEEIaiEEIAhBIGohCCAJQQJrIgkNAAsgCkEEcQ0BCyAGIARBAnRqIAEgBCACb0ECdGr9AAAA/QsAAAsCQCACQQBMDQAgBUEATA0AQQAhASADQaACbCEJA0AgBiABQQJ0aiEKQQAhBANAIAAgAyAMIAMgBGwiCEEGdGogByAIQQJ0aiAKIAIgBGxBAnRqIAJBAUECQQMgBSAEayIIQQJGIAhBBEZyIgsbQQFBAkEDIAsbIAhBAUYbIghBA0YbEQAAIAQgCGoiBCAFSA0ACyAAIAlqIQAgAUEIaiIBIAJIDQALCwvnBAIJfwt7IAFBAEoEQCAAQShqIQkgAUEDdCEMIAFBB3QhDSABQQZ0IQ4gBCAFQQN0aiEHIAQgBUECdGohCANAQX4hCyACIQUgCSEG/QwAAAAAAAAAAAAAAAAAAAAAIg8hEP0MAAAAAAAAAAAAAAAAAAAAACER/QwAAAAAAAAAAAAAAAAAAAAAIRL9DAAAAAAAAAAAAAAAAAAAAAAhE/0MAAAAAAAAAAAAAAAAAAAAACEUA0AgBkEIa/0BAAAiFSAFIA1q/QkAACIX/boBIBD9rgEhECAVIAUgDmr9CQAAIhj9ugEgEv2uASESIAb9AQAAIhYgBf0JAAAiGf26ASAT/a4BIRMgFiAX/boBIA/9rgEhDyAWIBj9ugEgEf2uASERIBUgGf26ASAU/a4BIRQgBUEEaiEFIAZBEGohBiALQQJqIgtBHkkNAAsgBCAE/QAAACAA/QAAACADIApBAnRqIgX9CQAA/eYBIBT9+gH95gH95AH9CwAAIAQgBP0AABAgAP0AABAgBf0JAAD95gEgE/36Af3mAf3kAf0LABAgCCAI/QAAACAA/QAAACAFIAFBAnRqIgb9CQAA/eYBIBL9+gH95gH95AH9CwAAIAggCP0AABAgAP0AABAgBv0JAAD95gEgEf36Af3mAf3kAf0LABAgByAH/QAAACAA/QAAACAFIAxqIgX9CQAA/eYBIBD9+gH95gH95AH9CwAAIAcgB/0AABAgAP0AABAgBf0JAAD95gEgD/36Af3mAf3kAf0LABAgCUGgAmohCSACQUBrIQIgAEGgAmohACAKQQFqIgogAUcNAAsLC7EDAgZ/CHsgAUEASgRAIABBKGohCCABQQZ0IQsgBCAFQQJ0aiEGA0BBfiEKIAIhBSAIIQf9DAAAAAAAAAAAAAAAAAAAAAAiDCEN/QwAAAAAAAAAAAAAAAAAAAAAIQ79DAAAAAAAAAAAAAAAAAAAAAAhDwNAIAdBCGv9AQAAIhAgBSALav0JAAAiEf26ASAN/a4BIQ0gB/0BAAAiEiAF/QkAACIT/boBIA79rgEhDiASIBH9ugEgDP2uASEMIBAgE/26ASAP/a4BIQ8gBUEEaiEFIAdBEGohByAKQQJqIgpBHkkNAAsgBCAE/QAAACAA/QAAACADIAlBAnRqIgX9CQAA/eYBIA/9+gH95gH95AH9CwAAIAQgBP0AABAgAP0AABAgBf0JAAD95gEgDv36Af3mAf3kAf0LABAgBiAG/QAAACAA/QAAACAFIAFBAnRqIgX9CQAA/eYBIA39+gH95gH95AH9CwAAIAYgBv0AABAgAP0AABAgBf0JAAD95gEgDP36Af3mAf3kAf0LABAgCEGgAmohCCACQUBrIQIgAEGgAmohACAJQQFqIgkgAUcNAAsLC4cHASJ7IAFBAEoEQCAE/QAAECEGIAT9AAAAIQcDQCAAQZgCav0BAAAhCCAAQYgCav0BAAAhCSAAQfgBav0BAAAhCiAAQegBav0BAAAhCyAAQdgBav0BAAAhDCAAQcgBav0BAAAhDSAAQbgBav0BAAAhDiAAQagBav0BAAAhDyAAQZgBav0BAAAhECAAQYgBav0BAAAhESAAQfgAav0BAAAhEiAAQegAav0BAAAhEyAAQdgAav0BAAAhFCAAQShq/QEAACEVIABBOGr9AQAAIRYgAEHIAGr9AQAAIRcgBCAHIAD9AAAAIAP9CQAA/eYBIABBkAJq/QEAACACQTxq/QkAACIY/boBIABBgAJq/QEAACACQThq/QkAACIZ/boBIABB8AFq/QEAACACQTRq/QkAACIa/boBIABB4AFq/QEAACACQTBq/QkAACIb/boBIABB0AFq/QEAACACQSxq/QkAACIc/boBIABBwAFq/QEAACACQShq/QkAACId/boBIABBsAFq/QEAACACQSRq/QkAACIe/boBIABBoAFq/QEAACACQSBq/QkAACIf/boBIABBkAFq/QEAACACQRxq/QkAACIg/boBIABBgAFq/QEAACACQRhq/QkAACIh/boBIABB8ABq/QEAACACQRRq/QkAACIi/boBIABB4ABq/QEAACACQRBq/QkAACIj/boBIABB0ABq/QEAACACQQxq/QkAACIk/boBIABBQGv9AQAAIAJBCGr9CQAAIiX9ugEgAEEwav0BAAAgAkEEav0JAAAiJv26ASAAQSBq/QEAACAC/QkAACIn/boB/a4B/a4B/a4B/a4B/a4B/a4B/a4B/a4B/a4B/a4B/a4B/a4B/a4B/a4B/a4B/foB/eYB/eQBIgf9CwAAIAQgBiAAQRBq/QAAACAD/QkAAP3mASAIIBj9ugEgCSAZ/boBIAogGv26ASALIBv9ugEgDCAc/boBIA0gHf26ASAOIB79ugEgDyAf/boBIBAgIP26ASARICH9ugEgEiAi/boBIBMgI/26ASAUICT9ugEgFyAl/boBIBYgJv26ASAVICf9ugH9rgH9rgH9rgH9rgH9rgH9rgH9rgH9rgH9rgH9rgH9rgH9rgH9rgH9rgH9rgH9+gH95gH95AEiBv0LABAgA0EEaiEDIAJBQGshAiAAQaACaiEAIAFBAWsiAQ0ACwsLzgkCEH8LeyABQQBKBEAgAkECdCEQIAFBAnQhDCABQQR0IRIgAkEMbCETIAJBA3QhFCACQQV0IRUgAkEATCERIAUhDwNAQQAhCCAEQQNOBEAgBSAOQQJ0aiENQQAhCkEDIQYgAyEHA0AgBiEIAkAgEQRA/QwAAAAAAAAAAAAAAAAAAAAAIhghGf0MAAAAAAAAAAAAAAAAAAAAACEa/QwAAAAAAAAAAAAAAAAAAAAAIRv9DAAAAAAAAAAAAAAAAAAAAAAhHP0MAAAAAAAAAAAAAAAAAAAAACEdDAELIAchBiAAIQkgAiEL/QwAAAAAAAAAAAAAAAAAAAAAIhghGf0MAAAAAAAAAAAAAAAAAAAAACEa/QwAAAAAAAAAAAAAAAAAAAAAIRv9DAAAAAAAAAAAAAAAAAAAAAAhHP0MAAAAAAAAAAAAAAAAAAAAACEdA0AgGCAJQRBq/QAAACIfIAYgFGr9CQAAIhb95gH95AEhGCAaIB8gBiAQav0JAAAiF/3mAf3kASEaIB0gCf0AAAAiICAG/QkAACIe/eYB/eQBIR0gGSAgIBb95gH95AEhGSAbICAgF/3mAf3kASEbIBwgHyAe/eYB/eQBIRwgBkEEaiEGIAlBIGohCSALQQFrIgsNAAsLIA0gASAKbEECdGoiBiAc/QsAECAGIB39CwAAIA0gCkEBaiABbEECdGoiBiAa/QsAECAGIBv9CwAAIA0gCkECaiABbEECdGoiBiAY/QsAECAGIBn9CwAAIAcgE2ohByAIIQogCEEDaiIGIARMDQALCwJAIAQgCEwNACARRQRAIAUgDkECdGohByADIAggEGxqIQoDQCAKIQkgACEGIAIhC/0MAAAAAAAAAAAAAAAAAAAAACIWIRcDQCAXIAb9AAAAIAn9CQAAIh795gH95AEhFyAWIAZBEGr9AAAAIB795gH95AEhFiAJQQRqIQkgBkEgaiEGIAtBAWsiCw0ACyAHIAEgCGxBAnRqIgYgFv0LABAgBiAX/QsAACAKIBBqIQogCEEBaiIIIARHDQALDAELIAghByAEIAhrQQNxIgsEQCAIIAtqIQcgCCAMbCEGIAshCQNAIAYgD2oiCv0MAAAAAAAAAAAAAAAAAAAAAP0LAAAgCkEQav0MAAAAAAAAAAAAAAAAAAAAAP0LAAAgBiAMaiEGIAlBAWsiCQ0ACwsgCCAEa0F8Sw0AIAcgDGwhDSAEIAdrIQkgDCAIIAtqIgZBAmpsIQogDCAGQQFqbCELIAwgBkEDamwhCCAPIQYDQCAGIA1qIgf9DAAAAAAAAAAAAAAAAAAAAAD9CwAAIAdBEGr9DAAAAAAAAAAAAAAAAAAAAAD9CwAAIAYgC2oiB0EQav0MAAAAAAAAAAAAAAAAAAAAAP0LAAAgB/0MAAAAAAAAAAAAAAAAAAAAAP0LAAAgBiAKaiIHQRBq/QwAAAAAAAAAAAAAAAAAAAAA/QsAACAH/QwAAAAAAAAAAAAAAAAAAAAA/QsAACAGIAhqIgdBEGr9DAAAAAAAAAAAAAAAAAAAAAD9CwAAIAf9DAAAAAAAAAAAAAAAAAAAAAD9CwAAIAYgEmohBiAJQQRrIgkNAAsLIA9BIGohDyAAIBVqIQAgDkEIaiIOIAFIDQALCwu2CQEEewJAIAFBAEwNAAJAAkACQCACDgIAAQILIAAgAkECdGohAANAIAAgAP0AAAAiAyAD/QwAAAAAAAAAAAAAAAAAAAAA/UT9DAAAgD8AAIA/AACAPwAAgD/9Tv3mAf0LAAAgAEEQaiEAIAJBBGoiAiABSA0ACwwCC0EAIQIDQCAAIAD9AAAAIgT9DAAAgD8AAIA/AACAPwAAgD8gBP3gAf3hAf0MAACuwgAArsIAAK7CAACuwv3pASID/Qw7qrg/O6q4PzuquD87qrg//eYB/WoiBf0Mg4BeOYOAXjmDgF45g4BeOf3mASADIAX9DACAMb8AgDG/AIAxvwCAMb/95gH95AH95AEiAyADIAMgAyADIAP9DGELtjphC7Y6YQu2OmELtjr95gH9DImICDyJiAg8iYgIPImICDz95AH95gH9DKuqKj2rqio9q6oqPauqKj395AH95gH9DKuqKj6rqio+q6oqPquqKj795AH95gH9DAAAAD8AAAA/AAAAPwAAAD/95AH95gH9DAAAgD8AAIA/AACAPwAAgD/95AH95gH9DAAAgD8AAIA/AACAPwAAgD/95AH9DAAAgD8AAIA/AACAPwAAgD8gBf34AUEX/asB/a4B/eYBIgMgBP0MAAAAAAAAAAAAAAAAAAAAAP1E/VIgA/0MAACAPwAAgD8AAIA/AACAP/3kAf3nAf3mAf0LAAAgAEEQaiEAIAJBBGoiAiABSA0ACwwBC0EAIQIDQCAAIAD9AAAAIgT9DAAAgD8AAIA/AACAPwAAgD/9DAAAgD8AAIA/AACAPwAAgD8gBP3gAf0M8wQ1P/MENT/zBDU/8wQ1P/3mASIFIAX94QH95gH9DAAArsIAAK7CAACuwgAArsL96QEiA/0MO6q4PzuquD87qrg/O6q4P/3mAf1qIgb9DIOAXjmDgF45g4BeOYOAXjn95gEgAyAG/QwAgDG/AIAxvwCAMb8AgDG//eYB/eQB/eQBIgP9DAAAgD8AAIA/AACAPwAAgD8gAyADIAMgAyAD/QxhC7Y6YQu2OmELtjphC7Y6/eYB/QyJiAg8iYgIPImICDyJiAg8/eQB/eYB/Qyrqio9q6oqPauqKj2rqio9/eQB/eYB/Qyrqio+q6oqPquqKj6rqio+/eQB/eYB/QwAAAA/AAAAPwAAAD8AAAA//eQB/eYB/eQB/eYB/eQBIAb9+AFBF/2rAf0MAACAPwAAgD8AAIA/AACAP/2uAf3mAf0MAACAPwAAgD8AAIA/AACAP/0MAACAPwAAgD8AAIA/AACAPyAF/QwFuqc+BbqnPgW6pz4Fuqc+/eYB/eQB/ecBIgMgAyADIAMgA/0MItyHPyLchz8i3Ic/ItyHP/3mAf0M4wC6v+MAur/jALq/4wC6v/3kAf3mAf0M4/C1P+PwtT/j8LU/4/C1P/3kAf3mAf0MjqmRvo6pkb6OqZG+jqmRvv3kAf3mAf0MBnmCPgZ5gj4GeYI+BnmCPv3kAf3mAf3mAf0MAAAAPwAAAD8AAAA/AAAAP/3mASID/eUBIAMgBP0MAAAAAAAAAAAAAAAAAAAAAP1E/VL95gH9CwAAIABBEGohACACQQRqIgIgAUgNAAsLC/cFAgR7BH8CQCABQQBMBEAMAQsgAUEBa0ECdkEBaiIGQQNxIQgCQAJAIAFBDUkEQP0MyvJJ8crySfHK8knxyvJJ8SECDAELIAZB/P///wdxIQn9DMrySfHK8knxyvJJ8crySfEhAiAAIQYDQCACIAb9AAAA/esBIAZBEGr9AAAA/esBIAZBIGr9AAAA/esBIAZBMGr9AAAA/esBIQIgBkFAayEGIAdBEGohByAJQQRrIgkNAAsgCEUNAQsgACAHQQJ0aiEGA0AgAiAG/QAAAP3rASECIAZBEGohBiAIQQFrIggNAAsLIAIgAiAC/Q0ICQoLDA0ODwABAgMEBQYH/esBIgIgAiAC/Q0EBQYHAAECAwwNDg8ICQoL/esBIAL9DQABAgMAAQIDAAECAwABAgMhBUEAIQb9DAAAAAAAAAAAAAAAAAAAAAAhAgNAIAAgAP0AAAAgBf3lASID/QsAACAD/QwAAKDBAACgwQAAoMEAAKDB/UQiBP1TBEAgBCAD/QwAAK7CAACuwgAArsIAAK7C/ekBIgP9DDuquD87qrg/O6q4PzuquD/95gH9aiIE/QyDgF45g4BeOYOAXjmDgF45/eYBIAMgBP0MAIAxvwCAMb8AgDG/AIAxv/3mAf3kAf3kASIDIAMgAyADIAMgA/0MYQu2OmELtjphC7Y6YQu2Ov3mAf0MiYgIPImICDyJiAg8iYgIPP3kAf3mAf0Mq6oqPauqKj2rqio9q6oqPf3kAf3mAf0Mq6oqPquqKj6rqio+q6oqPv3kAf3mAf0MAAAAPwAAAD8AAAA/AAAAP/3kAf3mAf0MAACAPwAAgD8AAIA/AACAP/3kAf3mAf0MAACAPwAAgD8AAIA/AACAP/3kASAE/fgBQRf9qwH9DAAAgD8AAIA/AACAPwAAgD/9rgH95gH9TiAC/eQBIQILIABBEGohACAGQQRqIgYgAUgNAAsLIAIgAiAC/Q0ICQoLDA0ODwABAgMEBQYH/eQBIgL9HwAgAv0fAZIL1AoDG38EewN9AkAgBEEATA0AIANBAEwNAEMAAIA/IAWykZUhKSAFQQJ0IQ8gBCAFbCIXQQJ0IRAgBUEBayIIQQRxIRkgByADQQJ0aiERIAhBAnYiGkEBaiIIQQNxIRggCEH+////B3EhGyAIQfz///8HcSIcQQJ0IR0gBUENSSEeIAEhEyAAIRQDQCABIAUgEmxBAnQiCGohHyAAIAhqISAgBiENIBQhFUEAIRYDQCAgIBYgF2xBAnRqISFDyvJJ8SEnQQAhCiATIQ4DQAJAIAVBAEwiIgRA/QwAAAAAAAAAAAAAAAAAAAAAISMMAQv9DAAAAAAAAAAAAAAAAAAAAAAhI0EAIQsgGgRAIBshDCAOIQggFSEJA0AgIyAJ/QAAACAI/QAAAP3mAf3kASAJQRBq/QAAACAIQRBq/QAAAP3mAf3kASEjIAhBIGohCCAJQSBqIQkgC0EIaiELIAxBAmsiDA0ACyAZDQELICMgISALQQJ0Ighq/QAAACAfIAogF2xBAnRqIAhq/QAAAP3mAf3kASEjCyAHIApBAnRqICkgIyAjICP9DQgJCgsMDQ4PAAECAwQFBgf95AEiI/0fACAj/R8BkpQiKDgCACAoICcgJyAoXRshJyAOIBBqIQ4gCkEBaiIKIANHDQALIBFByuWnin82AgQgEUHK5aeKfzYCACARQcrlp4p/NgIIICf9EyEm/QwAAAAAAAAAAAAAAAAAAAAAISNBACEJIAchCANAIAggCP0AAAAgJv3lAf0MAACuwgAArsIAAK7CAACuwv3pASIk/Qw7qrg/O6q4PzuquD87qrg//eYB/WoiJf0Mg4BeOYOAXjmDgF45g4BeOf3mASAkICX9DACAMb8AgDG/AIAxvwCAMb/95gH95AH95AEiJCAkICQgJCAkICT9DGELtjphC7Y6YQu2OmELtjr95gH9DImICDyJiAg8iYgIPImICDz95AH95gH9DKuqKj2rqio9q6oqPauqKj395AH95gH9DKuqKj6rqio+q6oqPquqKj795AH95gH9DAAAAD8AAAA/AAAAPwAAAD/95AH95gH9DAAAgD8AAIA/AACAPwAAgD/95AH95gH9DAAAgD8AAIA/AACAPwAAgD/95AEgJf34AUEX/asB/QwAAIA/AACAPwAAgD8AAIA//a4B/eYBIiT9CwAAICMgJP3kASEjIAhBEGohCCAJQQRqIgkgA0gNAAsgIkUEQCAjICMgI/0NCAkKCwwNDg8AAQIDBAUGB/3kASIj/R8AICP9HwGSISdBACELIBwhCSANIQgCQCAeRQRAA0AgCP0MAAAAAAAAAAAAAAAAAAAAAP0LAAAgCEEwav0MAAAAAAAAAAAAAAAAAAAAAP0LAAAgCEEgav0MAAAAAAAAAAAAAAAAAAAAAP0LAAAgCEEQav0MAAAAAAAAAAAAAAAAAAAAAP0LAAAgCEFAayEIIAlBBGsiCQ0ACyAdIQsgGEUNAQsgDSALQQJ0aiEIIBghCQNAIAj9DAAAAAAAAAAAAAAAAAAAAAD9CwAAIAhBEGohCCAJQQFrIgkNAAsLQwAAgD8gJ5UhJ0EAIQogAiEMA0AgJyAHIApBAnRqKgIAlP0TISNBACEIQQAhCQNAIAggDWoiDiAO/QAAACAjIAggDGr9AAAA/eYB/eQB/QsAACAIQRBqIQggCUEEaiIJIAVIDQALIAwgEGohDCAKQQFqIgogA0cNAAsLIA0gEGohDSAQIBVqIRUgFkEBaiIWIANHDQALIAIgD2ohAiAGIA9qIQYgDyATaiETIA8gFGohFCASQQFqIhIgBEcNAAsLCwCdAQ90YXJnZXRfZmVhdHVyZXMJKw9tdXRhYmxlLWdsb2JhbHMrE25vbnRyYXBwaW5nLWZwdG9pbnQrB3NpbWQxMjgrC2J1bGstbWVtb3J5KwhzaWduLWV4dCsPcmVmZXJlbmNlLXR5cGVzKwptdWx0aXZhbHVlKw9idWxrLW1lbW9yeS1vcHQrFmNhbGwtaW5kaXJlY3Qtb3Zlcmxvbmc=")))
return s}catch(r){return null}},
$S:148}
A.nZ.prototype={
$1(a){return this.a+a*this.b*4},
$S:2}
A.lS.prototype={
e9(a,b,c){var s=this,r=s.a,q=r.b,p=s.d,o=b*p,n=r.bg(q,o+c.length)
B.h.a6(n,0,a)
r=r.gbN()
r.toString
A.yi(r,"multiply",[s.b,s.c,p,q,b,q+o*4],t.H)
B.h.a6(c,0,A.bT(n,o,null))},
$ikE:1}
A.fK.prototype={
e9(a,b,c){var s=this,r=s.a,q=r.b,p=s.f,o=q+b*p*128
r.bg(q,b*(p*32+s.d+17*p))
s.ib(a,b,q)
s.f4(q,b,o)
B.h.a6(c,0,r.bg(o,c.length))},
ib(a,b,c){var s,r,q=this.f*32,p=this.a.bg(c,b*q),o=this.e
if(q===o){B.h.a6(p,0,a)
return}B.h.R(p,0,p.length,0)
for(s=0;s<b;s=r){r=s+1
B.h.a6(p,s*q,A.bT(a,s*o,r*o))}},
f4(a,b,c){var s,r=this,q=r.a.gbN()
q.toString
s=r.d
return A.yi(q,"multiply8",[r.b,r.c,s,r.f,a,b,c,c+b*s*4],t.H)},
$ikE:1}
A.bk.prototype={
ep(a,b,c){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e=this
if(c==null)return
s=e.a
r=s.f===8
if(r){q=s.c
p=s.r
p===$&&A.k()
o=A.aj(s.a,q,q+s.d*p)}else o=null
q=!1
if(o!=null){if(r){r=s.r
r===$&&A.k()
r=B.c.I(r,34)*32}else r=s.e
r=r-s.e<32
n=o}else{r=q
n=null}if(r){r=c.oU(n,s.d,s.e,e.b)
e.c=r
r=r!=null
e.d=r
if(r)return}r=s.d
m=(r+7&4294967288)>>>0
l=s.e
q=m*l
k=new Float32Array(q)
j=new Float32Array(l)
for(i=0;i<r;++i){s.c9(i,j)
h=B.c.I(i,8)*8*l+B.c.B(i,8)
for(g=0;g<l;++g){p=h+g*8
f=j[g]
if(!(p>=0&&p<q))return A.a(k,p)
k[p]=f}}e.c=c.jH(k,m,l)},
$2(a,a0){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b=this
t.B.a(a)
A.q(a0)
s=b.a
r=s.d
q=b.c
if(q==null)return A.Jf(s,b.b,a,a0)
s=(r+7&4294967288)>>>0
p=a0*s
o=new Float32Array(p)
q.e9(a,a0,o)
n=b.d
if(n&&s===r)return o
m=a0*r
if(p===m)l=o
else l=new Float32Array(m)
for(m=l.$flags|0,k=b.b,j=k.length,i=0;i<a0;++i){h=i*s
g=i*r
for(f=0;f<r;++f){e=g+f
d=h+f
if(!(d<p))return A.a(o,d)
d=o[d]
if(n)c=0
else{if(!(f<j))return A.a(k,f)
c=k[f]}m&2&&A.f(l)
if(!(e>=0&&e<l.length))return A.a(l,e)
l[e]=d+c}}return l}}
A.d7.prototype={
$2(a,b){t.B.a(a)
A.q(b)
return this.bQ(0,a,new Float32Array(a.length),b)},
bQ(a1,a2,a3,a4){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0
t.B.a(a3)
s=this.a
r=s.length
q=a2.length
p=new Float32Array(q)
for(o=this.b,n=o.length,m=this.c,l=a3.length,k=0;k<a4;++k){j=k*r
for(i=0,h=0;h<r;++h){g=j+h
if(!(g<q))return A.a(a2,g)
f=a2[g]
if(!(g<l))return A.a(a3,g)
f+=a3[g]
if(!(g<q))return A.a(p,g)
p[g]=f
i+=f}e=i/r
for(d=0,h=0;h<r;++h){g=j+h
if(!(g<q))return A.a(p,g)
c=p[g]-e
d+=c*c}b=1/Math.sqrt(d/r+m)
for(h=0;h<r;++h){g=j+h
if(!(g<q))return A.a(p,g)
f=p[g]
a=s[h]
if(!(h<n))return A.a(o,h)
a0=o[h]
if(!(g<q))return A.a(p,g)
p[g]=(f-e)*b*a+a0}}return p}}
A.uu.prototype={
$0(){var s,r,q,p,o,n,m=new Float64Array(6146),l=new A.uv()
for(s=0,r=0;r<6146;++r){q=r/512-6
if(!(r<6146))return A.a(m,r)
m[r]=q*s
p=l.$1(q)
o=l.$1(q+0.0009765625)
if(typeof o!=="number")return A.ab(o)
if(typeof p!=="number")return p.a5()
n=l.$1(q+0.001953125)
if(typeof n!=="number")return A.ab(n)
s+=0.0003255208333333333*(p+4*o+n)}return m},
$S:69}
A.uv.prototype={
$1(a){return Math.exp(-a*a/2)/Math.sqrt(6.283185307179586)},
$S:14}
A.og.prototype={
kE(a,b){var s,r,q,p,o,n,m,l,k,j,i,h=this,g=a.d
if(g.i(0,"general.architecture")!=="marian")throw A.e(B.cd)
s=new A.on(a)
r=new A.ol(a)
if(!J.H(s.$1("normalize_before"),0))throw A.e(B.cj)
q=A.q(s.$1("d_model"))
h.b!==$&&A.G()
h.b=q
p=A.q(s.$1("encoder.n_heads"))
h.c!==$&&A.G()
h.c=p
p=A.q(s.$1("pad_token_id"))
h.d!==$&&A.G()
h.d=p
p=A.q(s.$1("eos_token_id"))
h.e!==$&&A.G()
h.e=p
p=A.q(s.$1("decoder_start_token_id"))
h.f!==$&&A.G()
h.f=p
q=!J.H(s.$1("scale_embedding"),0)?Math.sqrt(q):1
h.r!==$&&A.G()
h.r=q
o=g.i(0,"marian.activation_function")
A:{if("relu"===o){g=B.bz
break A}if("swish"===o||"silu"===o){g=B.bA
break A}g=A.l(A.O('Activation "'+A.B(o)+'" is not supported',null,null))}h.w!==$&&A.G()
h.w=g
g=t.rn.a(r.$1("shared.embed.weight"))
h.y!==$&&A.G()
h.y=g
h.x!==$&&A.G()
n=h.x=new A.hq()
g=A.xv(g,J.jc(r.$1("final_logits_bias")),n)
h.z!==$&&A.G()
h.z=g
m=new A.ok(r,n)
l=new A.om(r)
k=new A.oj(m,l)
g=h.Q
j=0
for(;;){q=s.$1("encoder.n_layers")
if(typeof q!=="number")return A.ab(q)
if(!(j<q))break
i="enc.blk."+j
B.a.j(g,new A.fA(k.$1(i+".attn"),null,m.$1(i+".ffn_up"),m.$1(i+".ffn_down"),l.$1(i+".ffn_ln")));++j}g=h.as
j=0
for(;;){q=s.$1("decoder.n_layers")
if(typeof q!=="number")return A.ab(q)
if(!(j<q))break
i="dec.blk."+j
B.a.j(g,new A.fA(k.$1(i+".attn"),k.$1(i+".cross"),m.$1(i+".ffn_up"),m.$1(i+".ffn_down"),l.$1(i+".ffn_ln")));++j}},
gmw(){var s=this.z
s===$&&A.k()
return s},
jO(a,b,c){return new A.M(this.q_(a,b,c),t.l4)},
q_(a,b,c){var s=this
return function(){var r=a,q=b,p=c
var o=0,n=2,m=[],l,k,j,i,h,g,f,e,d,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5,b6,b7,b8,b9,c0,c1,c2,c3,c4,c5,c6,c7,c8,c9,d0,d1,d2,d3,d4,d5,d6,d7,d8,d9,e0,e1,e2,e3,e4,e5
return function $async$jO(e6,e7,e8){if(e7===1){m.push(e8)
o=n}for(;;)A:switch(o){case 0:e2={}
e3=s.a.oW(r,p)
e4=e3.a
e5=e4.length
o=e5===(p==null?1:2)?3:4
break
case 3:o=5
return e6.b=new A.fF(B.dW,""),1
case 5:o=1
break
case 4:l=t.t
k=A.d([],l)
for(j=0;j<e5;++j)k.push(j)
i=s.hB(e4,k)
e4=s.Q,k=e4.length,h=0
case 6:if(!(h<e4.length)){o=8
break}g=e4[h]
f=g.a
e=f.b.$2(i,e5)
d=f.c.$2(i,e5)
a0=f.e.bQ(0,i,s.hX(f,f.a.$2(i,e5),e5,new A.oo(e,d,e5)),e5)
a1=s.x
a1===$&&A.k()
a2=s.w
a2===$&&A.k()
i=g.e.bQ(0,a0,A.yo(a1,g.c,g.d,a2,a0,e5),e5)
o=9
return e6.b=null,1
case 9:case 7:e4.length===k||(0,A.o)(e4),++h
o=6
break
case 8:e4=A.d([],t.FE)
for(k=s.as,a0=k.length,h=0;h<k.length;k.length===a0||(0,A.o)(k),++h){a1=k[h].b
e4.push(new A.aD(a1.b.$2(i,e5),a1.c.$2(i,e5),e5))}a0=A.d([],t.wU)
for(a1=k.length,h=0;h<k.length;k.length===a1||(0,A.o)(k),++h)a0.push(B.dX)
a1=t.lc
e2.a=A.d([new A.cP(B.G,0,a0,B.e_)],a1)
a3=A.d([],a1)
a4=Math.min(e5*3+10,400)
a0=t.dT,a2=t.dm,a5=a2.h("Q<S.E>"),a6=t.B,a7=t.BF,a8=t.S,a9=a2.h("S.E"),b0=q*2,b1=t.yF,b2=t.f8,b3=t.oy,b4=t.mb,b5=t.qs,b6=q-1,b7=q===1,b8=0
case 10:if(!(b8<a4)){o=12
break}b9=e2.a.length
c0=A.d([],l)
for(c1=e2.a,c2=c1.length,h=0;h<c1.length;c1.length===c2||(0,A.o)(c1),++h){c3=c1[h].a
if(c3.length===0){c3=s.f
c3===$&&A.k()}else c3=B.a.gD(c3)
c0.push(c3)}c4=s.hB(c0,A.af(b9,b8,!1,a8))
c5=A.d(new Array(b9),b5)
for(c6=0;c6<b9;++c6)c5[c6]=new Float32Array(e5)
for(c0=A.Z(k,0,b2),c1=J.x(c0.a),c2=c0.b,c0=new A.y(c1,c2,A.j(c0).h("y<1>"));c0.k();){c7={}
c3=c0.c
c3=c3>=0?new A.m(c2+c3,c1.gn()):A.l(A.E())
c7.a=null
c7.a=c3.a
g=c3.b
f=g.a
c3=g.b
c3.toString
e=f.b.$2(c4,b9)
d=f.c.$2(c4,b9)
for(c8=A.Z(e2.a,0,b3),c9=J.x(c8.a),d0=c8.b,c8=new A.y(c9,d0,A.j(c8).h("y<1>"));c8.k();){d1={}
d2=c8.c
d2=d2>=0?new A.m(d0+d2,c9.gn()):A.l(A.E())
d1.a=null
d1.a=d2.a
d1=new A.ou(d1,s)
d2=d2.b.c
d3=c7.a
if(!(d3>=0&&d3<d2.length)){A.a(d2,d3)
o=1
break A}d4=A.T(d2[d3],b4)
d4.push(new A.aD(d1.$1(e),d1.$1(d),1))
B.a.m(d2,d3,d4)}c4=f.e.bQ(0,c4,s.hX(f,f.a.$2(c4,b9),b9,new A.op(e2,c7)),b9)
c3=c3.e.bQ(0,c4,s.hY(c3,c3.a.$2(c4,b9),b9,new A.oq(c7,e4),c5),b9)
c8=s.x
c8===$&&A.k()
c9=s.w
c9===$&&A.k()
c4=g.e.bQ(0,c3,A.yo(c8,g.c,g.d,c9,c3,b9),b9)}d5=A.d([],b1)
for(c0=A.Z(s.nn(c4,b9),0,a6),c1=J.x(c0.a),c2=c0.b,c0=new A.y(c1,c2,A.j(c0).h("y<1>"));c0.k();){c3=c0.c
c3=c3>=0?new A.m(c2+c3,c1.gn()):A.l(A.E())
d6=c3.a
for(c3=A.E_(c3.b,b0),c8=c3.length,h=0;h<c3.length;c3.length===c8||(0,A.o)(c3),++h){c9=c3[h]
d0=e2.a
if(!(d6>=0&&d6<d0.length)){A.a(d0,d6)
o=1
break A}B.a.j(d5,new A.aD(d0[d6].b+c9.b,d6,c9.a))}}B.a.ah(d5,new A.or())
d7=A.d([],a1)
c0=new A.eu(d5,0,b0,a2)
c0.kO(d5,0,b0,a0)
c0=new A.Q(c0,c0.gl(0),a5)
while(c0.k()){c1=c0.d
if(c1==null)c1=a9.a(c1)
d8=c1.a
d6=c1.b
d9=c1.c
if(d7.length===q)break
c1=e2.a
if(!(d6>=0&&d6<c1.length)){A.a(c1,d6)
o=1
break A}e0=c1[d6]
c1=A.T(e0.a,a8)
c1.push(d9)
c2=A.T(e0.c,a7)
c3=A.T(e0.d,a6)
if(!(d6<c5.length)){A.a(c5,d6)
o=1
break A}c3.push(c5[d6])
e1=new A.cP(c1,d8,c2,c3)
c1=s.e
c1===$&&A.k()
if(d9===c1)B.a.j(a3,e1)
else B.a.j(d7,e1)}e2.a=d7
o=13
return e6.b=null,1
case 13:if(e2.a.length===0){o=12
break}if(a3.length>=q){B.a.ah(a3,new A.os())
c0=B.a.gE(e2.a)
if(!(b6>=0&&b6<a3.length)){A.a(a3,b6)
o=1
break}c1=a3[b6]
if(c0.b/(b8+1)<=c1.b/c1.a.length||b7){o=12
break}}case 11:++b8
o=10
break
case 12:if(a3.length===0)B.a.F(a3,e2.a)
B.a.ah(a3,new A.ot())
o=14
return e6.b=s.nj(B.a.gE(a3),e3.b),1
case 14:case 1:return 0
case 2:return e6.c=m.at(-1),3}}}},
nj(a3,a4){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2
t.L.a(a4)
s=this.a.a3(a3.a)
r=t.S
q=B.a.ap(a4,-1,B.a3,r)+1
p=s.b
o=B.a.ap(p,-1,B.a3,r)+1
n=t.cE
m=J.eh(o,n)
for(l=0;l<o;++l)m[l]=new Float64Array(q)
k=A.af(o,0,!1,r)
for(p=A.Z(p,0,r),j=J.x(p.a),i=p.b,p=new A.y(j,i,A.j(p).h("y<1>")),h=a3.d;p.k();){g=p.c
g=g>=0?new A.m(i+g,j.gn()):A.l(A.E())
f=g.a
e=g.b
if(e<0)continue
if(!(e<o))return A.a(k,e)
B.a.m(k,e,k[e]+1)
for(g=A.Z(a4,0,r),d=J.x(g.a),c=g.b,g=new A.y(d,c,A.j(g).h("y<1>"));g.k();){b=g.c
b=b>=0?new A.m(c+b,d.gn()):A.l(A.E())
a=b.a
a0=b.b
if(a0>=0){if(!(e<m.length))return A.a(m,e)
b=m[e]
if(!(a0<b.length))return A.a(b,a0)
a1=b[a0]
if(!(f>=0&&f<h.length))return A.a(h,f)
a2=h[f]
if(!(a>=0&&a<a2.length))return A.a(a2,a)
a2=a2[a]
b.$flags&2&&A.f(b)
b[a0]=a1+a2}}}r=A.d([],t.t0)
for(p=A.Z(m,0,n),n=J.x(p.a),j=p.b,p=new A.y(n,j,A.j(p).h("y<1>"));p.k();){i={}
h=p.c
h=h>=0?new A.m(j+h,n.gn()):A.l(A.E())
i.a=i.b=null
i.b=h.a
i.a=h.b
r.push(new A.oi(i,q,k).$0())}return new A.fF(r,s.a)},
hB(a,b){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e=t.L
e.a(a)
e.a(b)
e=a.length
s=this.b
s===$&&A.k()
e*=s
r=new Float32Array(e)
q=new Float32Array(s)
p=B.c.I(s,2)
for(o=A.Z(a,0,t.S),n=J.x(o.a),m=o.b,o=new A.y(n,m,A.j(o).h("y<1>"));o.k();){l=o.c
l=l>=0?new A.m(m+l,n.gn()):A.l(A.E())
k=l.a
j=this.y
j===$&&A.k()
j.c9(l.b,q)
for(i=0;i<s;++i){if(!(k>=0&&k<b.length))return A.a(b,k)
h=b[k]/Math.pow(1e4,2*B.c.B(i,p)/s)
l=k*s+i
j=q[i]
g=this.r
g===$&&A.k()
f=i<p?Math.sin(h):Math.cos(h)
if(!(l>=0&&l<e))return A.a(r,l)
r[l]=j*g+f}}return r},
hY(b0,b1,b2,b3,b4){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9
t.zD.a(b3)
t.hE.a(b4)
s=this.b
s===$&&A.k()
r=new Float32Array(b2*s)
q=this.c
q===$&&A.k()
p=B.c.aG(s,q)
o=B.c.I(p,4)
n=1/Math.sqrt(p)
m=1/(q*this.as.length)
for(l=b4!=null,k=t.S,j=0;j<b2;++j){i=b3.$1(j)
h=J.ae(i)
g=h.ap(i,0,new A.oh(),k)
f=new Float64Array(g)
for(e=0;e<q;++e){d=e*p
c=B.c.I(j*s+d,4)
for(b=h.gu(i),a=0,a0=-1/0;b.k();){a1=b.gn()
a2=a1.a
a3=a1.c
for(a4=0;a4<a3;++a4,a=a6){a5=A.yl(b1,c,a2,B.c.I(a4*s+d,4),o)*n
a6=a+1
if(!(a>=0&&a<g))return A.a(f,a)
f[a]=a5
if(a5>a0)a0=a5}}for(a7=0,a4=0;a4<g;++a4){b=Math.exp(f[a4]-a0)
if(!(a4<g))return A.a(f,a4)
f[a4]=b
a7+=b}for(b=h.gu(i),a=0;b.k();){a1=b.gn()
a8=a1.b
a3=a1.c
for(a4=0;a4<a3;++a4){if(!(a>=0&&a<g))return A.a(f,a)
a5=f[a]/a7
A.Be(r,c,a8,B.c.I(a4*s+d,4),a5,o)
if(l){if(!(j<b4.length))return A.a(b4,j)
a1=b4[j]
if(!(a<a1.length))return A.a(a1,a)
a9=a1[a]
a1.$flags&2&&A.f(a1)
a1[a]=a9+a5*m}++a}}}}return b0.d.$2(r,b2)},
hX(a,b,c,d){return this.hY(a,b,c,d,null)},
nn(a,b){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e=this,d=e.mx(a,b),c=e.y
c===$&&A.k()
s=c.d
c=A.d([],t.qs)
for(r=0;r<b;r=q){q=r+1
c.push(A.bT(d,r*s,q*s))}for(p=c.length,o=0;o<c.length;c.length===p||(0,A.o)(c),++o){n=c[o]
m=e.d
m===$&&A.k()
n.$flags&2&&A.f(n)
l=n.length
if(!(m>=0&&m<l))return A.a(n,m)
n[m]=-1e9
m=e.x
m===$&&A.k()
k=m==null?null:m.k9(n)
if(k!=null){d=Math.log(k)
for(m=n.$flags|0,r=0;r<l;++r){j=n[r]
m&2&&A.f(n)
n[r]=j-d}continue}i=B.h.bF(n,B.bQ)
for(m=i-20,h=0,g=0;g<l;++g){f=n[g]
if(f>m)h+=Math.exp(f-i)}d=i+Math.log(h)
for(m=n.$flags|0,r=0;r<l;++r){j=n[r]
m&2&&A.f(n)
n[r]=j-d}}return c},
mx(a,b){return this.gmw().$2(a,b)}}
A.on.prototype={
$1(a){return A.q(this.a.d.i(0,"marian."+a))},
$S:10}
A.ol.prototype={
$1(a){var s=this.a.e.i(0,a)
return s==null?A.l(A.O('The model lacks "'+a+'"',null,null)):s},
$S:149}
A.ok.prototype={
$1(a){var s=this.a
return A.xv(s.$1(a+".weight"),J.jc(s.$1(a+".bias")),this.b)},
$S:46}
A.om.prototype={
$1(a){var s=this.a
return new A.d7(J.jc(s.$1(a+".weight")),J.jc(s.$1(a+".bias")),0.00001)},
$S:47}
A.oj.prototype={
$1(a){var s=this.a
return new A.ib(s.$1(a+"_q"),s.$1(a+"_k"),s.$1(a+"_v"),s.$1(a+"_o"),this.b.$1(a+"_ln"))},
$S:150}
A.oo.prototype={
$1(a){return A.d([new A.aD(this.a,this.b,this.c)],t.FE)},
$S:35}
A.ou.prototype={
$1(a){var s=this.a.a,r=this.b.b
r===$&&A.k()
return A.bT(a,s*r,(s+1)*r)},
$S:152}
A.op.prototype={
$1(a){var s,r=this.a.a
if(!(a<r.length))return A.a(r,a)
r=r[a].c
s=this.b.a
if(!(s>=0&&s<r.length))return A.a(r,s)
return r[s]},
$S:35}
A.oq.prototype={
$1(a){var s=this.b,r=this.a.a
if(!(r>=0&&r<s.length))return A.a(s,r)
return A.d([s[r]],t.FE)},
$S:35}
A.or.prototype={
$2(a,b){var s=t.dT
s.a(a)
return B.m.aj(s.a(b).a,a.a)},
$S:153}
A.os.prototype={
$2(a,b){var s=t.oy
s.a(a)
s.a(b)
return B.m.aj(b.b/b.a.length,a.b/a.a.length)},
$S:45}
A.ot.prototype={
$2(a,b){var s=t.oy
s.a(a)
s.a(b)
return B.m.aj(b.b/b.a.length,a.b/a.a.length)},
$S:45}
A.oi.prototype={
$0(){var s,r,q,p,o,n,m
for(s=this.b,r=this.a,q=r.a,p=q.length,o=0,n=1;n<s;++n){if(!(n<p))return A.a(q,n)
m=q[n]
if(!(o>=0&&o<p))return A.a(q,o)
if(m>q[o])o=n}if(!(o>=0&&o<p))return A.a(q,o)
s=q[o]
q=this.c
r=r.b
if(!(r>=0&&r<q.length))return A.a(q,r)
return new A.iI(o,s/q[r])},
$S:155}
A.oh.prototype={
$2(a,b){return A.q(a)+t.mb.a(b).c},
$S:156}
A.cP.prototype={}
A.fA.prototype={}
A.ib.prototype={}
A.oz.prototype={
kH(a){var s,r,q,p,o,n,m=this,l=a.d
if(l.i(0,"tokenizer.ggml.model")==="bert"){m.b=A.xJ(a)
return}s=new A.oB(a)
r=A.q(s.$1("bos"))
m.c!==$&&A.G()
m.c=r
r=A.q(s.$1("eos"))
m.d!==$&&A.G()
m.d=r
r=A.q(s.$1("unknown"))
m.e!==$&&A.G()
m.e=r
r=t.j
q=t.N
p=J.aq(r.a(l.i(0,"tokenizer.ggml.tokens")),q)
l=A.zC(p,r.a(l.i(0,"tokenizer.ggml.scores")),r.a(l.i(0,"tokenizer.ggml.token_type")))
m.f!==$&&A.G()
m.f=l
for(l=A.Z(p,0,q),r=J.x(l.a),q=l.b,l=new A.y(r,q,A.j(l).h("y<1>")),o=m.r;l.k();){n=l.c
n=n>=0?new A.m(q+n,r.gn()):A.l(A.E())
o.m(0,n.b,n.a)}},
bj(a){var s,r,q,p,o,n,m=this,l=m.b
if(l!=null)return l.oV(a,256)
s=B.b.bK(a,A.t("\\s+",!0,!1,!1))
r=A.J(s)
q=new A.a6(s,r.h("r(1)").a(new A.oA()),r.h("a6<1>"))
if(!q.gu(0).k()){s=m.c
s===$&&A.k()
r=m.d
r===$&&A.k()
return A.d([s,r],t.t)}s=m.c
s===$&&A.k()
s=A.d([s],t.t)
r=m.f
r===$&&A.k()
r=r.iX("\u2581"+q.T(0,"\u2581"))
r=A.aK(r,0,A.bQ(254,"count",t.S),A.J(r).c)
p=r.$ti
r=new A.Q(r,r.gl(0),p.h("Q<S.E>"))
o=m.r
p=p.h("S.E")
while(r.k()){n=r.d
n=o.i(0,n==null?p.a(n):n)
if(n==null){n=m.e
n===$&&A.k()}s.push(n)}r=m.d
r===$&&A.k()
s.push(r)
return s},
bq(a){return new A.M(this.kg(a),t.y7)},
kg(a){var s=this
return function(){var r=a
var q=0,p=2,o=[],n,m,l,k,j,i,h,g,f,e,d
return function $async$bq(b,c,a0){if(c===1){o.push(a0)
q=p}for(;;)A:switch(q){case 0:n=s.a,m=n.bq(s.bj(r)),l=m.$ti,m=new A.W(m.a(),l.h("W<1>")),l=l.c
case 3:if(!m.k()){q=4
break}k=m.b
if(k==null)k=l.a(k)
q=k==null?5:6
break
case 5:q=7
return b.b=null,1
case 7:q=3
break
case 6:j=n.a
j===$&&A.k()
i=new Float32Array(j)
for(h=k.length,g=0;g<h;++g){f=B.c.B(g,j)
if(!(f>=0&&f<j)){A.a(i,f)
q=1
break A}e=i[f]
d=k[g]
if(!(f<j)){A.a(i,f)
q=1
break A}i[f]=e+d}q=8
return b.b=A.JE(i),1
case 8:q=3
break
case 4:case 1:return 0
case 2:return b.c=o.at(-1),3}}}}}
A.oB.prototype={
$1(a){return A.q(this.a.d.i(0,"tokenizer.ggml."+a+"_token_id"))},
$S:10}
A.oA.prototype={
$1(a){return A.n(a).length!==0},
$S:5}
A.ov.prototype={
kF(a){var s,r,q,p,o,n,m,l,k,j,i,h=this
for(s=t.N,r=A.Z(h.a,0,s),q=J.x(r.a),p=r.b,r=new A.y(q,p,A.j(r).h("y<1>")),o=h.d;r.k();){n=r.c
n=n>=0?new A.m(p+n,q.gn()):A.l(A.E())
o.m(0,n.b,n.a)}r=a.d
q=t.j
q=A.zC(J.aq(q.a(r.i(0,"tokenizer.marian.source.pieces")),s),q.a(r.i(0,"tokenizer.marian.source.scores")),q.a(r.i(0,"tokenizer.marian.source.types")))
h.e!==$&&A.G()
h.e=q
m=r.i(0,"tokenizer.marian.source.charsmap")
if(t.p.b(m)){s=m.length>4
l=m}else{l=null
s=!1}if(s){k=A.aN(l,0,null).getUint32(0,!0)
s=4+k
j=A.aN(l,4,s)
r=A.d([],t.t)
for(i=0;i<k;i+=4)r.push(j.getUint32(i,!0))
h.f=new Uint32Array(A.ak(r))
h.r=A.aj(l,s,null)}},
oW(a,b){var s,r,q,p,o,n,m,l=this,k=t.t,j=A.d([],k),i=A.d([],k)
if(b!=null){k=l.d.i(0,">>"+b+"<<")
B.a.j(j,k==null?l.b:k)
B.a.j(i,-1)}k=l.e
k===$&&A.k()
k=k.iX(l.mF(a))
s=k.length
r=l.d
q=l.b
p=-1
o=0
for(;o<k.length;k.length===s||(0,A.o)(k),++o){n=k[o]
if(B.b.J(n,"\u2581"))++p
m=r.i(0,n)
B.a.j(j,m==null?q:m)
B.a.j(i,Math.max(p,0))}B.a.j(j,l.c)
B.a.j(i,-1)
return new A.iG(j,i)},
a3(a){var s,r,q,p,o,n,m,l,k,j,i
t.L.a(a)
s=new A.as("")
r=A.d([],t.t)
for(q=a.length,p=this.a,o=this.b,n=this.c,m=-1,l=0;l<a.length;a.length===q||(0,A.o)(a),++l){k=a[l]
if(k===n){B.a.j(r,-1)
continue}j=k===o?"":p.i(0,k)
if(B.b.J(j,"\u2581")||m<0)++m
B.a.j(r,m)
i=A.Y(j,"\u2581"," ")
s.a+=i}q=s.a
return new A.iJ(B.b.Z(q.charCodeAt(0)==0?q:q),r)},
mF(a){var s,r,q,p,o,n,m,l,k,j,i,h,g,f=this.f
if(f!=null){s=B.l.M(a)
r=new A.ig($.mB())
for(q=s.length,p=0;p<q;){o=A.E0(f,s,p)
n=o.a
m=o.b
if(n>0){l=this.r
k=l.length
j=m
for(;;){if(!(j<k))return A.a(l,j)
if(!(l[j]!==0))break;++j}r.j(0,A.aj(l,m,j))
p+=n}else{do{i=p+1
if(!(p>=0&&p<q))return A.a(s,p)
r.nH(s[p])
if(i<q){if(!(i>=0))return A.a(s,i)
l=(s[i]&192)===128}else l=!1
if(l){p=i
continue}else break}while(!0)
p=i}}h=B.j.iT(r.bt(),!0)}else h=a
q=B.b.bK(h,A.t(" +",!0,!1,!1))
l=A.J(q)
g=new A.a6(q,l.h("r(1)").a(new A.ox()),l.h("a6<1>"))
return!g.gu(0).k()?"":"\u2581"+g.T(0,"\u2581")}}
A.ox.prototype={
$1(a){return A.n(a).length!==0},
$S:5}
A.ow.prototype={
$1(a){return a>>>10<<(a>>>6&8)>>>0},
$S:2}
A.oX.prototype={
kL(a,b,c){var s,r,q,p,o,n,m=this
for(s=J.X(c),r=J.X(b),q=m.a,p=1/0,o=0;o<a.gl(a);++o){n=A.eL(r.i(b,o))
if(J.H(s.i(c,o),1))p=Math.min(p,n)
if(J.H(s.i(c,o),1)||J.H(s.i(c,o),4)){q.m(0,a.i(0,o),n)
m.b=Math.max(m.b,a.i(0,o).length)}}m.c!==$&&A.G()
m.c=p-10},
iX(a){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e=this,d=a.length,c=d+1,b=A.af(c,null,!1,t.u6)
B.a.m(b,0,0)
s=A.af(c,0,!1,t.S)
r=A.af(c,!0,!1,t.v)
for(q=e.a,p=0;p<d;++p){o=b[p]
if(o==null)continue
for(n=p+((a.charCodeAt(p)&64512)===55296&&p+1<d?2:1),m=n,l=!1;m<=Math.min(d,p+e.b);++m){k=q.i(0,B.b.v(a,p,m))
if(k==null)continue
if(m===n)l=!0
if(!(m<c))return A.a(b,m)
j=b[m]
if(j==null||o+k>j){B.a.m(b,m,o+k)
B.a.m(s,m,p)
B.a.m(r,m,!0)}}if(!l){if(!(n<c))return A.a(b,n)
j=b[n]
if(j!=null){i=e.c
i===$&&A.k()
j=o+i>j}else j=!0}else j=!1
if(j){j=e.c
j===$&&A.k()
B.a.m(b,n,o+j)
B.a.m(s,n,p)
B.a.m(r,n,!1)}}h=A.d([],t.s)
for(g=!1;d>0;d=s[d]){if(!(d<c))return A.a(s,d)
f=B.b.v(a,s[d],d)
if(!r[d]&&g)B.a.sD(h,f+B.a.gD(h))
else B.a.j(h,f)
g=!r[d]}c=t.q6
c=A.T(new A.bY(h,c),c.h("S.E"))
return c}}
A.jx.prototype={
dj(a,b){return this.pZ(t.a.a(a),b)},
pZ(a,b){var $async$dj=A.a0(function(c,d){switch(c){case 2:n=q
s=n.pop()
break
case 1:o.push(d)
s=p}for(;;)switch(s){case 0:e=A.A9()
l=a.length,k=m.a,j=m.b,i=0
case 3:if(!(i<a.length)){s=5
break}h=k.jO(a[i],j,b),g=h.$ti,h=new A.W(h.a(),g.h("W<1>")),g=g.c
case 6:if(!h.k()){s=7
break}f=h.b
if(f==null)f=g.a(f)
s=f!=null?8:9
break
case 8:s=10
q=[1]
return A.eM(A.Ad(f),$async$dj,r)
case 10:case 9:s=11
return A.eM(e.de(0),$async$dj,r)
case 11:s=6
break
case 7:case 4:a.length===l||(0,A.o)(a),++i
s=3
break
case 5:case 1:return A.eM(null,0,r)
case 2:return A.eM(o.at(-1),1,r)}})
var s=0,r=A.AT($async$dj,t.vH),q,p=2,o=[],n=[],m=this,l,k,j,i,h,g,f,e
return A.B6(r)},
$izT:1}
A.rS.prototype={
de(a){var s=0,r=A.a5(t.H),q,p=this,o
var $async$de=A.a0(function(b,c){if(b===1)return A.a2(c,r)
for(;;)switch(s){case 0:o=p.a
if(o.giY()<30){s=1
break}s=3
return A.C(A.zb(B.a4,t.H),$async$de)
case 3:o.b_()
case 1:return A.a3(q,r)}})
return A.a4($async$de,r)}}
A.jw.prototype={
bj(a){return this.oX(t.a.a(a))},
oX(a){var $async$bj=A.a0(function(b,c){switch(b){case 2:n=q
s=n.pop()
break
case 1:o.push(c)
s=p}for(;;)switch(s){case 0:f=A.A9()
l=a.length,k=m.a,j=0
case 3:if(!(j<a.length)){s=5
break}i=k.bq(a[j]),h=i.$ti,i=new A.W(i.a(),h.h("W<1>")),h=h.c
case 6:if(!i.k()){s=7
break}g=i.b
if(g==null)g=h.a(g)
s=g!=null?8:9
break
case 8:s=10
q=[1]
return A.eM(A.Ad(g),$async$bj,r)
case 10:case 9:s=11
return A.eM(f.de(0),$async$bj,r)
case 11:s=6
break
case 7:case 4:a.length===l||(0,A.o)(a),++j
s=3
break
case 5:case 1:return A.eM(null,0,r)
case 2:return A.eM(o.at(-1),1,r)}})
var s=0,r=A.AT($async$bj,t.B),q,p=2,o=[],n=[],m=this,l,k,j,i,h,g,f
return A.B6(r)},
$iza:1}
A.qB.prototype={
kU(a){var s,r,q,p,o,n,m,l,k,j=this
for(s=A.Z(j.a,0,t.N),r=J.x(s.a),q=s.b,s=new A.y(r,q,A.j(s).h("y<1>")),p=j.e;s.k();){o=s.c
o=o>=0?new A.m(q+o,r.gn()):A.l(A.E())
n=o.b
p.m(0,n,o.a)
j.f=Math.max(j.f,n.length)}s=a.d
m=s.i(0,"tokenizer.folio.split")
if(typeof m=="string"){j.r=!0
j.x=A.A2(m)
l=t.jS.a(s.i(0,"tokenizer.folio.replace"))
if(l==null)l=B.u
for(s=J.X(l),r=j.w,k=0;k<s.gl(l);k+=2)B.a.j(r,new A.m(A.A2(A.n(s.i(l,k))),A.n(s.i(l,k+1))))}},
fq(a){var s,r,q,p,o
if(!this.r){s=$.Cn()
s=A.bv(A.e2(A.Y(a,s,"")),0,null)
r=$.Co()
s=A.Y(s,r,"")
return A.Y(s,"\u03a3","\u03c3").toLowerCase()}s=A.bv(A.e2(a),0,null)
r=$.Cm()
q=A.Y(s.toLowerCase(),r,"")
for(s=this.w,r=s.length,p=0;p<s.length;s.length===r||(0,A.o)(s),++p){o=s[p]
q=A.Y(q,o.a,o.b)}return q},
fv(a){var s,r,q,p,o,n,m,l,k=this,j=a.length
if(j>100&&new A.aI(a).gl(0)>100)return A.d([k.d],t.t)
s=t.t
r=A.d([],s)
for(q=k.e,p=0;p<j;p=n){o=p===0?"":"##"
n=Math.min(j,p+k.f)
m=null
for(;;){if(n>p){m=q.i(0,o+B.b.v(a,p,n))
l=m==null}else l=!1
if(!l)break;--n}if(m==null)return A.d([k.d],s)
B.a.j(r,m)}return r},
oV(a,b){var s,r,q=this,p=A.d([q.b],t.t),o=q.fq(a)
o=q.x.am(0,o)
s=A.j(o)
r=s.h("ee<i.E,b>")
B.a.F(p,A.xI(new A.ee(o,s.h("i<b>(i.E)").a(new A.qC(q)),r),b-2,r.h("i.E")))
p.push(q.c)
return p}}
A.qC.prototype={
$1(a){var s=t.lQ.a(a).i(0,0)
s.toString
return this.a.fv(s)},
$S:157}
A.p7.prototype={}
A.jp.prototype={
dP(a,b,c){var s=0,r=A.a5(t.ey),q,p=this,o,n
var $async$dP=A.a0(function(d,e){if(d===1)return A.a2(e,r)
for(;;)switch(s){case 0:o=A.xE(a,b)
n=A
s=3
return A.C(p.be(o),$async$dP)
case 3:q=n.pa(e)
s=1
break
case 1:return A.a3(q,r)}})
return A.a4($async$dP,r)},
$ixl:1}
A.h4.prototype={
pb(){if(this.w)throw A.e(A.be("Can't finalize a finalized Request."))
this.w=!0
return B.bP},
p(a){return this.a+" "+this.b.p(0)}}
A.mP.prototype={
$2(a,b){return A.n(a).toLowerCase()===A.n(b).toLowerCase()},
$S:158}
A.mQ.prototype={
$1(a){return B.b.gO(A.n(a).toLowerCase())},
$S:10}
A.mR.prototype={
eo(a,b,c,d,e,f,g){var s=this.b
if(s<100)throw A.e(A.aY("Invalid status code "+s+".",null))
else{s=this.d
if(s!=null&&s<0)throw A.e(A.aY("Invalid content length "+A.B(s)+".",null))}}}
A.p8.prototype={
b4(){return"RequestCredentials."+this.b}}
A.eZ.prototype={
be(a){return this.k8(a)},
k8(b6){var s=0,r=A.a5(t.Cj),q,p=2,o=[],n=[],m=this,l,k,j,i,h,g,f,e,d,c,b,a,a0,a1,a2,a3,a4,a5,a6,a7,a8,a9,b0,b1,b2,b3,b4,b5
var $async$be=A.a0(function(b7,b8){if(b7===1){o.push(b8)
s=p}for(;;)switch(s){case 0:if(m.b)throw A.e(A.z7("HTTP request failed. Client is already closed.",b6.b))
a5=v.G
l=A.aa(new a5.AbortController())
a6=m.c
B.a.j(a6,l)
k=null
b6.ki()
s=3
return A.C(new A.f_(A.zQ(b6.y,t.L)).jI(),$async$be)
case 3:j=b8
p=5
i=b6
h=null
g=!1
f=null
a7=b6.b
a8=a7.p(0)
a9=!J.cV(j)?j:null
b0=t.N
e=A.w(b0,t.K)
d=b6.y.length
c=null
if(d!=null){c=d
J.dw(e,"content-length",c)}for(b1=b6.r,b1=new A.aG(b1,A.j(b1).h("aG<1,2>")).gu(0);b1.k();){b2=b1.d
b2.toString
b=b2
J.dw(e,b.a,b.b)}e=A.J8(e)
e.toString
A.aa(e)
b1=A.aa(l.signal)
s=8
return A.C(A.wP(A.aa(a5.fetch(a8,{method:b6.a,headers:e,body:a9,credentials:"same-origin",redirect:"follow",signal:b1})),t.q),$async$be)
case 8:a=b8
a0=A.b6(A.aa(a.headers).get("content-length"))
a1=a0!=null?A.ep(a0,null):null
if(a1==null&&a0!=null){e=A.z7("Invalid content-length header ["+a0+"].",a7)
throw A.e(e)}a2=A.w(b0,b0)
e=A.aa(a.headers)
a5=new A.mY(a2)
if(typeof a5=="function")A.l(A.aY("Attempting to rewrap a JS function.",null))
b3=function(b9,c0){return function(c1,c2,c3){return b9(c0,c1,c2,c3,arguments.length)}}(A.G6,a5)
b3[$.x3()]=a5
e.forEach(b3)
e=k
e=e==null?null:J.Db(e)
e=A.G1(a7,a,e)
a7=A.q(a.status)
a5=a2
a9=a1
A.aP(A.n(a.url))
b0=A.n(a.statusText)
e=new A.kB(A.BO(e),b6,a7,b0,a9,a5,!1,!0)
e.eo(a7,a9,a5,!1,!0,b0,b6)
q=e
n=[1]
s=6
break
n.push(7)
s=6
break
case 5:p=4
b5=o.pop()
a3=A.au(b5)
a4=A.bi(b5)
e=k
if(e!=null)e.a=null
A.AZ(a3,a4,b6.b)
n.push(7)
s=6
break
case 4:n=[2]
case 6:p=2
B.a.aH(a6,l)
s=n.pop()
break
case 7:case 1:return A.a3(q,r)
case 2:return A.a2(o.at(-1),r)}})
return A.a4($async$be,r)},
aO(){var s,r,q
for(s=this.c,r=s.length,q=0;q<s.length;s.length===r||(0,A.o)(s),++q)s[q].abort()
this.b=!0}}
A.mY.prototype={
$3(a,b,c){A.n(a)
this.a.m(0,A.n(b).toLowerCase(),a)},
$2(a,b){return this.$3(a,b,null)},
$C:"$3",
$R:2,
$D(){return[null]},
$S:159}
A.ui.prototype={
$1(a){return A.fP(this.a,this.b,t.m5.a(a),this.c)},
$S:160}
A.uK.prototype={
$0(){var s=this.a,r=s.a,q=null
if(r!=null){q=r
s.a=null
q.iP()}},
$S:0}
A.uL.prototype={
$0(){var s=0,r=A.a5(t.H),q=1,p=[],o=this,n,m,l,k,j
var $async$$0=A.a0(function(a,b){if(a===1){p.push(b)
s=q}for(;;)switch(s){case 0:k=o.b
if(k!=null)k.$0()
q=3
o.a.c=!0
s=6
return A.C(A.wP(A.aa(o.c.cancel()),t.X),$async$$0)
case 6:q=1
s=5
break
case 3:q=2
j=p.pop()
n=A.au(j)
m=A.bi(j)
if(!o.a.b)A.AZ(n,m,o.d)
s=5
break
case 2:s=1
break
case 5:return A.a3(null,r)
case 1:return A.a2(p.at(-1),r)}})
return A.a4($async$$0,r)},
$S:63}
A.f_.prototype={
jI(){var s=new A.U($.V,t.Dy),r=new A.cd(s,t.qn),q=new A.ic(new A.mZ(r),new Uint8Array(1024))
this.aP(t.eU.a(q.gdT(q)),!0,q.gfe(),r.god())
return s}}
A.mZ.prototype={
$1(a){return this.a.cz(new Uint8Array(A.ak(t.L.a(a))))},
$S:38}
A.dB.prototype={
p(a){var s=this.b.p(0)
return"ClientException: "+this.a+", uri="+s}}
A.kr.prototype={}
A.ks.prototype={}
A.fm.prototype={}
A.kB.prototype={}
A.cK.prototype={
jL(){var s=A.zr(this.a,this.b)
return""+s.b+":"+s.a},
p(a){return A.e3(this).p(0)+"["+this.jL()+"]"}}
A.ki.prototype={
gfp(){return this.a.e},
p(a){var s=this.a
return A.e3(this).p(0)+"["+s.jL()+"]: "+s.e},
$iK:1}
A.v.prototype={
C(a,b){var s=this.G(new A.cK(a,b))
return s instanceof A.P?-1:s.b},
gaC(){return B.dZ},
bc(a,b){},
p(a){return A.e3(this).p(0)}}
A.hJ.prototype={}
A.ag.prototype={
p(a){return this.h1(0)+": "+A.B(this.e)},
gY(){return this.e}}
A.P.prototype={
gY(){return A.l(A.Ec(this))},
p(a){return this.h1(0)+": "+this.e}}
A.F.prototype={
G(a){return A.HO()},
H(a,b){var s,r=this
if(b==null)return!1
if(r===b)return!0
if(!(b instanceof A.F)||A.e3(b)!==A.e3(r))return!1
s=J.H(r.a,b.a)
if(!s)return!1
for(s=r.b;!1;){if(0>=0)return A.a(s,0)
return!1}return!0},
gO(a){var s,r,q,p=A.bt(A.e3(this),this.a,B.i,B.i)
for(s=this.b,r=0;!1;++r){q=s[r]
p=A.bt(p,q,B.i,B.i)}return p},
p(a){var s=A.e3(this).p(0),r=A.B(this.a)
return s+"("+r+")"},
$ip9:1}
A.dD.prototype={
G(a){var s,r=a.a,q=a.b,p=this.a.C(r,q)
if(p<0)return new A.P(this.b,r,q)
s=B.b.v(r,q,p)
return new A.ag(s,r,p,t.y)},
C(a,b){return this.a.C(a,b)},
p(a){var s=this.cg(0)
return s+"["+this.b+"]"}}
A.hv.prototype={
G(a){var s,r,q=this.a.G(a)
if(q instanceof A.P)return q
s=this.$ti
r=s.y[1].a(this.b.$1(q.gY()))
return new A.ag(r,q.a,q.b,s.h("ag<2>"))},
C(a,b){var s=this.a.C(a,b)
return s}}
A.um.prototype={
$1(a){var s,r,q
A.n(a)
s=this.a
r=s?new A.aI(a):new A.bM(a)
q=r.gaw(r)
r=s?new A.aI(a):new A.bM(a)
return new A.aS(q,r.gaw(r))},
$S:161}
A.un.prototype={
$3(a,b,c){var s,r,q
A.n(a)
A.n(b)
A.n(c)
s=this.a
r=s?new A.aI(a):new A.bM(a)
q=r.gaw(r)
r=s?new A.aI(c):new A.bM(c)
return new A.aS(q,r.gaw(r))},
$S:162}
A.cp.prototype={
p(a){return A.e3(this).p(0)}}
A.hQ.prototype={
b0(a){return this.a===a},
p(a){return this.cf(0)+"("+this.a+")"}}
A.d_.prototype={
b0(a){return this.a},
p(a){return this.cf(0)+"("+this.a+")"}}
A.k7.prototype={
kC(a){var s,r,q,p,o,n,m,l,k,j,i
for(s=a.length,r=this.a,q=this.c,p=q.length,o=q.$flags|0,n=0;n<s;++n){m=a[n]
for(l=m.a-r,k=m.b-r;l<=k;++l){j=B.c.K(l,5)
if(!(j<p))return A.a(q,j)
i=q[j]
o&2&&A.f(q)
q[j]=(i|1<<(l&31))>>>0}}},
b0(a){var s=this.a,r=!1
if(s<=a)if(a<=this.b){s=a-s
s=(this.c[B.c.K(s,5)]&1<<(s&31))>>>0!==0}else s=r
else s=r
return s},
p(a){var s=this
return s.cf(0)+"("+s.a+", "+s.b+", "+A.B(s.c)+")"}}
A.ke.prototype={
b0(a){return!this.a.b0(a)},
p(a){return this.cf(0)+"("+this.a.p(0)+")"}}
A.aS.prototype={
b0(a){return this.a<=a&&a<=this.b},
p(a){return this.cf(0)+"("+this.a+", "+this.b+")"}}
A.kp.prototype={
kM(a){var s,r,q,p,o,n,m,l
for(s=a.length,r=this.a,q=r.$flags|0,p=0,o=0;o<s;++o){n=a[o]
m=p+1
q&2&&A.f(r)
l=r.length
if(!(p<l))return A.a(r,p)
r[p]=n.a
p=m+1
if(!(m<l))return A.a(r,m)
r[m]=n.b}},
b0(a){var s,r,q,p=this.a,o=p.length-2
for(s=0;s<=o;){r=(s+B.c.K(o-s,1)&4294967294)>>>0
q=p[r]
if(q<=a&&a<=p[r+1])return!0
else if(a<q)o=r-2
else s=r+2}return!1},
p(a){return this.cf(0)+"("+A.B(this.a)+")"}}
A.kP.prototype={
b0(a){if(a<256)switch(a){case 9:case 10:case 11:case 12:case 13:case 32:case 133:case 160:return!0
default:return!1}switch(a){case 5760:case 8192:case 8193:case 8194:case 8195:case 8196:case 8197:case 8198:case 8199:case 8200:case 8201:case 8202:case 8232:case 8233:case 8239:case 8287:case 12288:case 65279:return!0
default:return!1}}}
A.x0.prototype={
$1(a){var s
A.q(a)
s=B.es.i(0,a)
if(s!=null)return s
if(a<32)return"\\x"+B.b.bE(B.c.dh(a,16),2,"0")
return A.a7(a)},
$S:32}
A.wO.prototype={
$1(a){A.q(a)
return new A.aS(a,a)},
$S:163}
A.wN.prototype={
$2(a,b){var s,r=t.kB
r.a(a)
r.a(b)
r=a.a
s=b.a
return r!==s?r-s:a.b-b.b},
$S:164}
A.h8.prototype={
G(a){var s,r,q,p,o=this.a,n=o[0].G(a)
if(!(n instanceof A.P))return n
for(s=o.length,r=this.b,q=n,p=1;p<s;++p){n=o[p].G(a)
if(!(n instanceof A.P))return n
q=r.$2(q,n)}return q},
C(a,b){var s,r,q,p
for(s=this.a,r=s.length,q=-1,p=0;p<r;++p){q=s[p].C(a,b)
if(q>=0)return q}return q}}
A.b5.prototype={
gaC(){return A.d([this.a],t.C)},
bc(a,b){var s=this
s.bY(a,b)
if(s.a.H(0,a))s.a=A.j(s).h("v<b5.T>").a(b)}}
A.hL.prototype={
G(a){var s,r,q=this.a.G(a)
if(q instanceof A.P)return q
s=this.b.G(q)
if(s instanceof A.P)return s
r=this.$ti
q=r.h("+(1,2)").a(new A.m(q.gY(),s.gY()))
return new A.ag(q,s.a,s.b,r.h("ag<+(1,2)>"))},
C(a,b){b=this.a.C(a,b)
if(b<0)return-1
b=this.b.C(a,b)
if(b<0)return-1
return b},
gaC(){return A.d([this.a,this.b],t.C)},
bc(a,b){var s=this
s.bY(a,b)
if(s.a.H(0,a))s.a=s.$ti.h("v<1>").a(b)
if(s.b.H(0,a))s.b=s.$ti.h("v<2>").a(b)}}
A.p0.prototype={
$1(a){this.b.h("@<0>").t(this.c).h("+(1,2)").a(a)
return this.a.$2(a.a,a.b)},
$S(){return this.d.h("@<0>").t(this.b).t(this.c).h("1(+(2,3))")}}
A.hM.prototype={
G(a){var s,r,q,p=this,o=p.a.G(a)
if(o instanceof A.P)return o
s=p.b.G(o)
if(s instanceof A.P)return s
r=p.c.G(s)
if(r instanceof A.P)return r
q=p.$ti
s=q.h("+(1,2,3)").a(new A.aD(o.gY(),s.gY(),r.gY()))
return new A.ag(s,r.a,r.b,q.h("ag<+(1,2,3)>"))},
C(a,b){b=this.a.C(a,b)
if(b<0)return-1
b=this.b.C(a,b)
if(b<0)return-1
b=this.c.C(a,b)
if(b<0)return-1
return b},
gaC(){return A.d([this.a,this.b,this.c],t.C)},
bc(a,b){var s=this
s.bY(a,b)
if(s.a.H(0,a))s.a=s.$ti.h("v<1>").a(b)
if(s.b.H(0,a))s.b=s.$ti.h("v<2>").a(b)
if(s.c.H(0,a))s.c=s.$ti.h("v<3>").a(b)}}
A.p1.prototype={
$1(a){var s=this
s.b.h("@<0>").t(s.c).t(s.d).h("+(1,2,3)").a(a)
return s.a.$3(a.a,a.b,a.c)},
$S(){var s=this
return s.e.h("@<0>").t(s.b).t(s.c).t(s.d).h("1(+(2,3,4))")}}
A.hN.prototype={
G(a){var s,r,q,p,o=this,n=o.a.G(a)
if(n instanceof A.P)return n
s=o.b.G(n)
if(s instanceof A.P)return s
r=o.c.G(s)
if(r instanceof A.P)return r
q=o.d.G(r)
if(q instanceof A.P)return q
p=o.$ti
r=p.h("+(1,2,3,4)").a(new A.eG([n.gY(),s.gY(),r.gY(),q.gY()]))
return new A.ag(r,q.a,q.b,p.h("ag<+(1,2,3,4)>"))},
C(a,b){var s=this
b=s.a.C(a,b)
if(b<0)return-1
b=s.b.C(a,b)
if(b<0)return-1
b=s.c.C(a,b)
if(b<0)return-1
b=s.d.C(a,b)
if(b<0)return-1
return b},
gaC(){var s=this
return A.d([s.a,s.b,s.c,s.d],t.C)},
bc(a,b){var s=this
s.bY(a,b)
if(s.a.H(0,a))s.a=s.$ti.h("v<1>").a(b)
if(s.b.H(0,a))s.b=s.$ti.h("v<2>").a(b)
if(s.c.H(0,a))s.c=s.$ti.h("v<3>").a(b)
if(s.d.H(0,a))s.d=s.$ti.h("v<4>").a(b)}}
A.p3.prototype={
$1(a){var s=this,r=s.b.h("@<0>").t(s.c).t(s.d).t(s.e).h("+(1,2,3,4)").a(a).a
return s.a.$4(r[0],r[1],r[2],r[3])},
$S(){var s=this
return s.f.h("@<0>").t(s.b).t(s.c).t(s.d).t(s.e).h("1(+(2,3,4,5))")}}
A.hO.prototype={
G(a){var s,r,q,p,o,n=this,m=n.a.G(a)
if(m instanceof A.P)return m
s=n.b.G(m)
if(s instanceof A.P)return s
r=n.c.G(s)
if(r instanceof A.P)return r
q=n.d.G(r)
if(q instanceof A.P)return q
p=n.e.G(q)
if(p instanceof A.P)return p
o=n.$ti
q=o.h("+(1,2,3,4,5)").a(new A.iQ([m.gY(),s.gY(),r.gY(),q.gY(),p.gY()]))
return new A.ag(q,p.a,p.b,o.h("ag<+(1,2,3,4,5)>"))},
C(a,b){var s=this
b=s.a.C(a,b)
if(b<0)return-1
b=s.b.C(a,b)
if(b<0)return-1
b=s.c.C(a,b)
if(b<0)return-1
b=s.d.C(a,b)
if(b<0)return-1
b=s.e.C(a,b)
if(b<0)return-1
return b},
gaC(){var s=this
return A.d([s.a,s.b,s.c,s.d,s.e],t.C)},
bc(a,b){var s=this
s.bY(a,b)
if(s.a.H(0,a))s.a=s.$ti.h("v<1>").a(b)
if(s.b.H(0,a))s.b=s.$ti.h("v<2>").a(b)
if(s.c.H(0,a))s.c=s.$ti.h("v<3>").a(b)
if(s.d.H(0,a))s.d=s.$ti.h("v<4>").a(b)
if(s.e.H(0,a))s.e=s.$ti.h("v<5>").a(b)}}
A.p4.prototype={
$1(a){var s=this,r=s.b.h("@<0>").t(s.c).t(s.d).t(s.e).t(s.f).h("+(1,2,3,4,5)").a(a).a
return s.a.$5(r[0],r[1],r[2],r[3],r[4])},
$S(){var s=this
return s.r.h("@<0>").t(s.b).t(s.c).t(s.d).t(s.e).t(s.f).h("1(+(2,3,4,5,6))")}}
A.hP.prototype={
G(a){var s,r,q,p,o,n,m,l,k=this,j=k.a.G(a)
if(j instanceof A.P)return j
s=k.b.G(j)
if(s instanceof A.P)return s
r=k.c.G(s)
if(r instanceof A.P)return r
q=k.d.G(r)
if(q instanceof A.P)return q
p=k.e.G(q)
if(p instanceof A.P)return p
o=k.f.G(p)
if(o instanceof A.P)return o
n=k.r.G(o)
if(n instanceof A.P)return n
m=k.w.G(n)
if(m instanceof A.P)return m
l=k.$ti
n=l.h("+(1,2,3,4,5,6,7,8)").a(new A.iR([j.gY(),s.gY(),r.gY(),q.gY(),p.gY(),o.gY(),n.gY(),m.gY()]))
return new A.ag(n,m.a,m.b,l.h("ag<+(1,2,3,4,5,6,7,8)>"))},
C(a,b){var s=this
b=s.a.C(a,b)
if(b<0)return-1
b=s.b.C(a,b)
if(b<0)return-1
b=s.c.C(a,b)
if(b<0)return-1
b=s.d.C(a,b)
if(b<0)return-1
b=s.e.C(a,b)
if(b<0)return-1
b=s.f.C(a,b)
if(b<0)return-1
b=s.r.C(a,b)
if(b<0)return-1
b=s.w.C(a,b)
if(b<0)return-1
return b},
gaC(){var s=this
return A.d([s.a,s.b,s.c,s.d,s.e,s.f,s.r,s.w],t.C)},
bc(a,b){var s=this
s.bY(a,b)
if(s.a.H(0,a))s.a=s.$ti.h("v<1>").a(b)
if(s.b.H(0,a))s.b=s.$ti.h("v<2>").a(b)
if(s.c.H(0,a))s.c=s.$ti.h("v<3>").a(b)
if(s.d.H(0,a))s.d=s.$ti.h("v<4>").a(b)
if(s.e.H(0,a))s.e=s.$ti.h("v<5>").a(b)
if(s.f.H(0,a))s.f=s.$ti.h("v<6>").a(b)
if(s.r.H(0,a))s.r=s.$ti.h("v<7>").a(b)
if(s.w.H(0,a))s.w=s.$ti.h("v<8>").a(b)}}
A.p5.prototype={
$1(a){var s=this,r=s.b.h("@<0>").t(s.c).t(s.d).t(s.e).t(s.f).t(s.r).t(s.w).t(s.x).h("+(1,2,3,4,5,6,7,8)").a(a).a
return s.a.$8(r[0],r[1],r[2],r[3],r[4],r[5],r[6],r[7])},
$S(){var s=this
return s.y.h("@<0>").t(s.b).t(s.c).t(s.d).t(s.e).t(s.f).t(s.r).t(s.w).t(s.x).h("1(+(2,3,4,5,6,7,8,9))")}}
A.ek.prototype={
bc(a,b){var s,r,q,p
this.bY(a,b)
for(s=this.a,r=s.length,q=this.$ti.h("v<ek.R>"),p=0;p<r;++p)if(s[p].H(0,a))B.a.m(s,p,q.a(b))},
gaC(){return this.a}}
A.cv.prototype={
G(a){var s,r,q=this.a.G(a)
if(!(q instanceof A.P))return q
s=this.$ti
r=s.c.a(this.b)
return new A.ag(r,a.a,a.b,s.h("ag<1>"))},
C(a,b){var s=this.a.C(a,b)
return s<0?b:s}}
A.hS.prototype={
G(a){var s,r,q,p,o=this,n=o.b.G(a)
if(n instanceof A.P)return n
s=o.a.G(n)
if(s instanceof A.P)return s
r=o.c.G(s)
if(r instanceof A.P)return r
q=o.$ti
p=q.c.a(s.gY())
return new A.ag(p,r.a,r.b,q.h("ag<1>"))},
C(a,b){b=this.b.C(a,b)
if(b<0)return-1
b=this.a.C(a,b)
if(b<0)return-1
return this.c.C(a,b)},
gaC(){return A.d([this.b,this.a,this.c],t.C)},
bc(a,b){var s=this
s.h2(a,b)
if(s.b.H(0,a))s.b=b
if(s.c.H(0,a))s.c=b}}
A.jC.prototype={
G(a){var s=a.b,r=a.a
if(s<r.length)s=new A.P(this.a,r,s)
else s=new A.ag(null,r,s,t.kX)
return s},
C(a,b){return b<a.length?-1:b},
p(a){return this.cg(0)+"["+this.a+"]"}}
A.dC.prototype={
G(a){var s=this.$ti,r=s.c.a(this.a)
return new A.ag(r,a.a,a.b,s.h("ag<1>"))},
C(a,b){return b},
p(a){return this.cg(0)+"["+A.B(this.a)+"]"}}
A.js.prototype={
p(a){return this.cg(0)+"["+this.b+"]"}}
A.fk.prototype={
G(a){var s,r=a.a,q=a.b
if(q<r.length&&this.a.b0(r.charCodeAt(q))){s=r[q]
return new A.ag(s,r,q+1,t.y)}return new A.P(this.b,r,q)},
C(a,b){return b<a.length&&this.a.b0(a.charCodeAt(b))?b+1:-1}}
A.jd.prototype={
G(a){var s,r=a.a,q=a.b
if(q<r.length){s=r[q]
return new A.ag(s,r,q+1,t.y)}return new A.P(this.b,r,q)},
C(a,b){return b<a.length?b+1:-1}}
A.kC.prototype={
G(a){var s=a.a,r=a.b,q=this.a
if(B.b.aa(s,q,r))return new A.ag(q,s,r+q.length,t.y)
return new A.P(this.b,s,r)},
C(a,b){var s=this.a
return B.b.aa(a,s,b)?b+s.length:-1}}
A.hX.prototype={
G(a){var s,r,q,p=a.a,o=a.b,n=p.length
if(o<n){s=p.charCodeAt(o)
r=o+1
if((s&64512)===55296&&r<n){q=p.charCodeAt(r)
if((q&64512)===56320){s=65536+((s&1023)<<10)+(q&1023);++r}}if(this.a.b0(s)){n=B.b.v(p,o,r)
return new A.ag(n,p,r,t.y)}}return new A.P(this.b,p,o)},
C(a,b){var s,r,q,p=a.length
if(b<p){s=b+1
r=a.charCodeAt(b)
if((r&64512)===55296&&s<p){q=a.charCodeAt(s)
if((q&64512)===56320){r=65536+((r&1023)<<10)+(q&1023)
b=s+1}else b=s}else b=s
if(this.a.b0(r))return b}return-1}}
A.je.prototype={
G(a){var s,r=a.a,q=a.b,p=r.length
if(q<p){s=q+1
if((r.charCodeAt(q)&64512)===55296&&s<p&&(r.charCodeAt(s)&64512)===56320)++s
p=B.b.v(r,q,s)
return new A.ag(p,r,s,t.y)}return new A.P(this.b,r,q)},
C(a,b){var s,r=a.length
if(b<r){s=b+1
return(a.charCodeAt(b)&64512)===55296&&s<r&&(a.charCodeAt(s)&64512)===56320?s+1:s}return-1}}
A.kq.prototype={
G(a){var s=this,r=a.a,q=a.b,p=r.length,o=s.d,n=s.a,m=q,l=0
for(;;){if(!(l<o&&m<p&&n.b0(r.charCodeAt(m))))break;++m;++l}if(l>=s.c){o=B.b.v(r,q,m)
o=new A.ag(o,r,m,t.y)}else o=new A.P(s.b,r,m)
return o},
C(a,b){var s=a.length,r=this.d,q=this.a,p=0
for(;;){if(!(p<r&&b<s&&q.b0(a.charCodeAt(b))))break;++b;++p}return p>=this.c?b:-1},
p(a){var s=this,r=s.cg(0),q=s.d
return r+"["+s.b+", "+s.c+".."+A.B(q===9007199254740991?"*":q)+"]"}}
A.bO.prototype={
G(a){var s,r,q,p,o,n,m,l,k,j=this
for(s=j.b,r=j.$ti,q=r.h("p<1>"),p=a,o=null,n=0;n<s;p=m){m=j.a.G(p)
if(m instanceof A.P)return m
if(o==null){o=A.d([],q)
l=o}else l=o
B.a.j(l,m.gY());++n}if(o==null)o=A.d([],q)
for(s=j.c;;p=m){k=j.e.G(p)
if(k instanceof A.P){if(o.length>=s)return k
m=j.a.G(p)
if(m instanceof A.P)return k
B.a.j(o,m.gY())}else{r.h("h<1>").a(o)
return new A.ag(o,p.a,p.b,r.h("ag<h<1>>"))}}},
C(a,b){var s,r,q,p,o=this
for(s=o.b,r=b,q=0;q<s;r=p){p=o.a.C(a,r)
if(p<0)return-1;++q}for(s=o.c;;r=p)if(o.e.C(a,r)<0){if(q>=s)return-1
p=o.a.C(a,r)
if(p<0)return-1;++q}else return r}}
A.hs.prototype={
gaC(){return A.d([this.a,this.e],t.C)},
bc(a,b){this.h2(a,b)
if(this.e.H(0,a))this.e=b}}
A.hH.prototype={
G(a){var s,r,q,p,o,n,m,l,k=this
for(s=k.b,r=k.$ti,q=r.h("p<1>"),p=a,o=null,n=0;n<s;p=m){m=k.a.G(p)
if(m instanceof A.P)return m
if(o==null){o=A.d([],q)
l=o}else l=o
B.a.j(l,m.gY());++n}if(o==null)o=A.d([],q)
for(s=k.c;o.length<s;p=m){m=k.a.G(p)
if(m instanceof A.P)break
B.a.j(o,m.gY())}r.h("h<1>").a(o)
return new A.ag(o,p.a,p.b,r.h("ag<h<1>>"))},
C(a,b){var s,r,q,p,o=this
for(s=o.b,r=b,q=0;q<s;r=p){p=o.a.C(a,r)
if(p<0)return-1;++q}for(s=o.c;q<s;r=p){p=o.a.C(a,r)
if(p<0)break;++q}return r}}
A.er.prototype={
p(a){var s=this.cg(0),r=this.c
return s+"["+this.b+".."+A.B(r===9007199254740991?"*":r)+"]"}}
A.hG.prototype={
gn(){var s=this.w
s===$&&A.k()
return s},
k(){var s,r,q,p,o,n,m,l,k=this
if(k.r)return!1
for(s=k.b,r=s.length,q=t.ju,p=k.d,o=k.a;n=k.f,n<r;){m=o.G(new A.cK(s,n))
if(m instanceof A.ag){l=m.b
r=k.$ti.c.a(m.e)
k.w=r
k.f=l>n?l:n+1
k.c.$4$buffer$start$stop(r,s,n,l)
return!0}++k.f
p.$1(q.a(m))}k.r=!0
k.e.$2$buffer$position(s,n)
return!1},
$ia1:1}
A.bg.prototype={
p(a){var s,r=this,q=r.a
if(q!=null){s=r.b.c
s="PUBLIC "+s+q+s
q=s}else q="SYSTEM"
s=r.d.c
s=q+" "+s+r.c+s
return s.charCodeAt(0)==0?s:s},
gO(a){return A.bt(this.c,this.a,B.i,B.i)},
H(a,b){if(b==null)return!1
return b instanceof A.bg&&this.a==b.a&&this.c===b.c}}
A.kV.prototype={
or(a){var s=a.length
if(s>1&&a[0]==="#"){if(s>2){s=a[1]
s=s==="x"||s==="X"}else s=!1
if(s)return this.hv(B.b.L(a,2),16)
else return this.hv(B.b.L(a,1),10)}else return B.ep.i(0,a)},
hv(a,b){var s=A.ep(a,b)
if(s==null||s<0||1114111<s)return null
return A.a7(s)},
iZ(a,b){switch(b.a){case 0:return A.cT(a,$.CP(),t.A.a(t.I.a(A.Is())),null)
case 1:return A.cT(a,$.CB(),t.A.a(t.I.a(A.Ir())),null)}}}
A.ua.prototype={
$1(a){return"&#x"+B.c.dh(A.q(a),16).toUpperCase()+";"},
$S:32}
A.dR.prototype={
a3(a){var s,r,q,p,o=B.b.b9(a,"&",0)
if(o<0)return a
s=B.b.v(a,0,o)
for(;;o=p){++o
r=A.GA(a,o)
if(o<r){q=this.or(B.b.v(a,o,r))
if(q!=null){s+=q
o=r+1}else s+="&"}else s+="&"
p=B.b.b9(a,"&",o)
if(p===-1){s+=B.b.L(a,o)
break}s+=B.b.v(a,o,p)}return s.charCodeAt(0)==0?s:s}}
A.aL.prototype={
b4(){return"XmlAttributeType."+this.b}}
A.c0.prototype={
b4(){return"XmlNodeType."+this.b}}
A.r2.prototype={
gfp(){return this.a}}
A.l1.prototype={
ghV(){var s,r,q,p,o=this,n=o.as$
if(n===$){if(o.gA(o)!=null&&o.gU()!=null){s=o.gA(o)
s.toString
r=o.gU()
r.toString
q=A.zr(s,r)
p=A.d([q.b,q.a],t.t)}else p=B.d2
o.as$!==$&&A.bp()
n=o.as$=p}return n},
gjl(){var s,r,q,p,o=this
if(o.gA(o)==null||o.gU()==null)s=""
else{r=o.z$
if(r===$){q=o.ghV()[0]
o.z$!==$&&A.bp()
o.z$=q
r=q}p=o.Q$
if(p===$){q=o.ghV()[1]
o.Q$!==$&&A.bp()
o.Q$=q
p=q}s=" at "+r+":"+p}return s}}
A.r9.prototype={
p(a){return"XmlParentException: "+this.a}}
A.l6.prototype={
p(a){return"XmlParserException: "+this.a+this.gjl()},
$iK:1,
gA(a){return this.b},
gU(){return this.c}}
A.mn.prototype={}
A.l8.prototype={
p(a){return"XmlTagException: "+this.a+this.gjl()},
$iK:1,
gA(a){return this.d},
gU(){return this.e}}
A.mp.prototype={}
A.l5.prototype={
p(a){return"XmlNodeTypeException: "+this.a}}
A.fr.prototype={
gu(a){var s=new A.kW(A.d([],t.ha))
s.jy(this.a)
return s}}
A.kW.prototype={
jy(a){var s=this.a
B.a.F(s,J.yU(a.gaC()))
B.a.F(s,J.yU(a.gc6()))},
gn(){var s=this.b
s===$&&A.k()
return s},
k(){var s=this.a,r=s.length
if(r===0)return!1
else{if(0>=r)return A.a(s,-1)
s=s.pop()
this.b=s
this.jy(s)
return!0}},
$ia1:1}
A.ra.prototype={
$1(a){t.D.a(a)
return a instanceof A.fu||a instanceof A.i2},
$S:165}
A.rb.prototype={
$1(a){return t.D.a(a).gY()},
$S:166}
A.qJ.prototype={
gc6(){return B.aX},
cd(a,b){return null}}
A.fs.prototype={
k6(a,b){var s=this.cd(a,b==null?null:b)
return s==null?null:s.b},
k5(a){return this.k6(a,null)},
cd(a,b){var s,r,q,p=A.yk(a,b==null?null:b)
for(s=this.gc6().a,r=A.J(s),s=new J.b0(s,s.length,r.h("b0<1>")),r=r.c;s.k();){q=s.d
if(q==null)q=r.a(q)
if(p.$1(q))return q}return null},
gc6(){return this.c$}}
A.qK.prototype={
gaC(){return B.aY}}
A.dS.prototype={
ej(a){var s,r,q,p=A.yk(a,null)
for(s=this.gaC().a,r=A.J(s),s=new J.b0(s,s.length,r.h("b0<1>")),r=r.c;s.k();){q=s.d
if(q==null)q=r.a(q)
if(q instanceof A.dQ&&p.$1(q))return q}return null},
gaC(){return this.b$}}
A.di.prototype={}
A.r6.prototype={}
A.r5.prototype={}
A.r8.prototype={
gbb(){return null},
gj4(){return!1},
fc(a){return this.iq()},
d2(a){return this.iq()},
iq(){return A.l(A.aF(this.p(0)+" does not have a parent"))}}
A.aM.prototype={
gbb(){return this.a$},
gj4(){return this.a$!=null},
fc(a){var s=this
A.j(s).h("aM.T").a(a)
if(s.gbb()!=null)A.l(A.xM("Node already has a parent, copy or remove it first",s,s.gbb()))
s.a$=a},
d2(a){var s=this
A.j(s).h("aM.T").a(a)
if(s.gbb()!==a)A.l(A.xM("Node already has a non-matching parent",s,a))
s.a$=null}}
A.rc.prototype={
gY(){return null}}
A.bh.prototype={}
A.l3.prototype={
jM(){var s,r=new A.as(""),q=A.EU(r,null,!1)
this.af(q)
s=r.a
return s.charCodeAt(0)==0?s:s},
p(a){return this.jM()}}
A.dh.prototype={
gba(){return B.br},
af(a){var s,r,q
this.a.af(a)
s=a.a
s.a+="="
r=this.c
q=r.c
q=q+a.b.iZ(this.b,r)+q
s.a+=q
return null},
gbl(){return this.a},
gY(){return this.b}}
A.lU.prototype={}
A.lV.prototype={}
A.i2.prototype={
gba(){return B.Z},
af(a){var s=a.a,r=(s.a+="<![CDATA[")+this.a
s.a=r
s.a=r+"]]>"
return null}}
A.kS.prototype={
gba(){return B.a1},
af(a){var s=a.a,r=(s.a+="<!--")+this.a
s.a=r
s.a=r+"-->"
return null}}
A.kT.prototype={
gY(){return this.a}}
A.lW.prototype={}
A.kU.prototype={
gY(){if(this.c$.a.length===0)return""
var s=this.jM()
return B.b.v(s,6,s.length-2)},
gba(){return B.al},
af(a){var s=a.a
s.a+="<?xml"
a.jS(this)
s.a+="?>"
return null}}
A.lX.prototype={}
A.lY.prototype={}
A.kX.prototype={
gba(){return B.am},
af(a){var s,r=a.a,q=(r.a+="<!DOCTYPE")+" "
r.a=q
q=r.a=q+this.a
s=this.b
if(s!=null){r.a=q+" "
q=s.p(0)
q=r.a+=q}s=this.c
if(s!=null){q+=" "
r.a=q
q+="["
r.a=q
s=q+s
r.a=s
s=r.a=s+"]"
q=s}r.a=q+">"
return null}}
A.lZ.prototype={}
A.kY.prototype={
gba(){return B.ii},
af(a){return a.q9(this)}}
A.m_.prototype={}
A.dQ.prototype={
gba(){return B.O},
af(a){return a.qa(this)},
gbl(){return this.b}}
A.m0.prototype={}
A.m1.prototype={}
A.m2.prototype={}
A.m3.prototype={}
A.m4.prototype={}
A.a_.prototype={}
A.mg.prototype={}
A.mh.prototype={}
A.mi.prototype={}
A.mj.prototype={}
A.mk.prototype={}
A.ml.prototype={}
A.mm.prototype={}
A.l7.prototype={
gba(){return B.a_},
af(a){var s=a.a,r=s.a=(s.a+="<?")+this.c,q=this.a
if(q.length!==0){r+=" "
s.a=r
q=s.a=r+q
r=q}s.a=r+"?>"
return null}}
A.fu.prototype={
gba(){return B.a0},
af(a){var s=a.a,r=A.cT(this.a,$.yN(),t.A.a(t.I.a(A.Bo())),null)
s.a+=r
return null}}
A.kR.prototype={
i(a,b){var s,r,q,p,o=this
o.$ti.c.a(b)
s=o.c
if(!s.S(b)){s.m(0,b,o.a.$1(b))
for(r=o.b,q=A.j(s).h("b2<1>");s.a>r;){p=new A.b2(s,q).gu(0)
if(!p.k())A.l(A.E())
s.aH(0,p.gn())}}s=s.i(0,b)
s.toString
return s}}
A.fq.prototype={
G(a){var s,r=a.a,q=a.b,p=r.length,o=q<p?B.b.b9(r,this.a,q):p
p=o===-1?p:o
if(p-q<this.b)return new A.P("Unable to parse character data.",r,q)
else{s=B.b.v(r,q,p)
return new A.ag(s,r,p,t.y)}},
C(a,b){var s=a.length,r=b<s?B.b.b9(a,this.a,b):s
s=r===-1?s:r
return s-b<this.b?-1:s}}
A.i3.prototype={
p(a){return this.a},
H(a,b){var s
if(b==null)return!1
if(!(b instanceof A.j0))return!1
s=this.d
if(s!=null||b.d!=null)return this.c===b.c&&s==b.d
return this.a===b.a},
gO(a){return A.bt(this.c,this.d,B.i,B.i)},
af(a){a.a.a+=this.a
return null}}
A.j0.prototype={}
A.mc.prototype={}
A.md.prototype={}
A.vE.prototype={
$1(a){t.hF.a(a)
return!0},
$S:20}
A.vF.prototype={
$1(a){return t.hF.a(a).gbl().d===this.a},
$S:20}
A.vG.prototype={
$1(a){return t.hF.a(a).gbl().a===this.a},
$S:20}
A.vH.prototype={
$1(a){return t.hF.a(a).gbl().c===this.a},
$S:20}
A.vI.prototype={
$1(a){t.hF.a(a)
return a.gbl().c===this.a&&a.gbl().d===this.b},
$S:20}
A.l4.prototype={
G(a){var s,r=a.a,q=a.b,p=this.C(r,q)
if(p<0)s=new A.P(this.a,r,q)
else{s=B.b.v(r,q,p)
s=new A.ag(s,r,p,t.y)}return s},
C(a,b){var s,r,q,p,o=a.length
if(b>=o)return-1
if(!(b>=0))return A.a(a,b)
s=a.charCodeAt(b)
if(s<128){r=$.yE()
if(!(s<r.length))return A.a(r,s)
if((r[s]&1)===0)return-1;++b}else{b=$.yJ().C(a,b)
if(b<0)return-1}while(b<o){if(!(b>=0))return A.a(a,b)
q=a.charCodeAt(b)
if(q<128){r=$.yE()
if(!(q<r.length))return A.a(r,q)
if((r[q]&2)===0)break;++b}else{p=$.yI().C(a,b)
if(p<0)break
b=p}}return b}}
A.ub.prototype={
$0(){var s,r,q,p=new Uint8Array(128)
for(s=0;s<128;++s){r=A.a7(s)
q=$.yJ()
if(q.C(r,0)>=0){q=p[s]
if(!(s<128))return A.a(p,s)
p[s]=q|1}q=$.yI()
if(q.C(r,0)>=0){q=p[s]
if(!(s<128))return A.a(p,s)
p[s]=q|2}}return p},
$S:168}
A.i4.prototype={
j(a,b){var s,r,q=this,p=q.$ti.c
p.a(b)
s=!1
if(!b.gj4())if(J.cV(b.gaC())){s=q.c
s===$&&A.k()
s=b!==s}if(s){p=q.d
p===$&&A.k()
A.ER(b,p)
B.a.j(q.b,b)
p=q.c
p===$&&A.k()
b.fc(p)
return}r=A.y4(q,p)
r.fi(0,b)
r.iO()},
F(a,b){var s,r=this.$ti
r.h("i<1>").a(b)
if(t.j.b(b)&&b.length===0)return
s=A.y4(this,r.c)
s.p7(b)
s.iO()},
m(a,b,c){var s,r=this.$ti.c
r.a(c)
A.zI(b,this)
s=A.y4(this,r)
s.fi(0,c)
s.oc(b,b+1)},
aH(a,b){var s=this.$ti,r=s.c.b(b)?B.a.b9(this.a,s.c.a(b),0):-1
if(r<0)return!1
this.cE(0,r)
return!0},
cE(a,b){var s,r,q
A.zI(b,this)
s=this.b
if(!(b>=0&&b<s.length))return A.a(s,b)
r=s[b]
q=this.c
q===$&&A.k()
r.d2(q)
B.a.cE(s,b)
return r},
ca(a){var s=this.a.length
if(s===0)throw A.e(A.zg(0,this,"index",null,0))
return this.cE(0,s-1)}}
A.mf.prototype={
gju(){var s,r,q,p=this,o=p.d
if(o===$){s=A.w(p.$ti.c,t.S)
for(r=p.c.b,q=0;q<r.length;++q)s.m(0,r[q],q)
p.d!==$&&A.bp()
p.d=s
o=s}return o},
fi(a,b){this.$ti.c.a(b)
if(this.a.j(0,b))B.a.j(this.b,b)},
p7(a){var s
for(s=J.x(this.$ti.h("i<1>").a(a));s.k();)this.fi(0,s.gn())},
iv(){var s,r,q,p,o,n,m=this.c,l=m.c
l===$&&A.k()
for(s=this.b,r=s.length,q=0;q<s.length;s.length===r||(0,A.o)(s),++q){p=s[q]
o=m.d
o===$&&A.k()
if(!o.q(0,p.gba()))A.l(A.EQ("Got "+p.gba().p(0)+", but expected one of "+o.T(0,", "),p,o))
if(J.cV(p.gaC())&&p!==l)continue
for(n=l;n!=null;n=n.gbb())if(n===p)throw A.e(A.xM("Cannot add an ancestor node as a child",p,l))}},
ni(a){var s,r,q,p,o,n,m,l,k,j=this,i=j.b
if(!B.a.aN(i,new A.u_(j)))return 0
s=A.d([],t.t)
for(r=i.length,q=j.c,p=0;p<i.length;i.length===r||(0,A.o)(i),++p){o=i[p]
n=o.gbb()
m=q.c
m===$&&A.k()
if(n===m){n=j.gju().i(0,o)
n.toString
B.a.j(s,n)}}B.a.ah(s,new A.u0())
for(i=s.length,r=q.b,l=0,p=0;p<s.length;s.length===i||(0,A.o)(s),++p){k=s[p]
if(k<a)++l
if(!(k<r.length))return A.a(r,k)
n=r[k]
m=q.c
m===$&&A.k()
n.d2(m)
B.a.cE(r,k)}return l},
nh(){return this.ni(-1)},
ig(){var s,r,q,p,o,n,m,l
for(s=this.b,r=s.length,q=this.c,p=0;p<s.length;s.length===r||(0,A.o)(s),++p){o=s[p]
n=o.gbb()
m=q.c
m===$&&A.k()
if(n!==m){l=o.gbb()
if(l!=null)if(o instanceof A.dh)J.yV(l.gc6(),o)
else J.yV(l.gaC(),o)}}},
ha(){var s,r,q,p,o,n
for(s=this.b,r=s.length,q=this.c,p=0;p<s.length;s.length===r||(0,A.o)(s),++p){o=s[p]
n=q.c
n===$&&A.k()
o.fc(n)}},
iO(){var s=this
s.iv()
s.nh()
s.ig()
B.a.F(s.c.b,s.b)
s.ha()},
oc(a,b){var s,r,q,p,o,n,m,l,k,j,i,h,g,f,e=this
e.iv()
s=A.d([],t.t)
r=e.b
q=0
if(B.a.aN(r,new A.u1(e)))for(p=r.length,o=e.c,n=0;n<r.length;r.length===p||(0,A.o)(r),++n){m=r[n]
l=m.gbb()
k=o.c
k===$&&A.k()
if(l===k){j=e.gju().i(0,m)
l=!1
if(j!=null){l=j<a||j>=b
i=j}else i=null
if(l){B.a.j(s,i)
if(typeof i!=="number")return i.bJ()
if(i<a)++q}}}B.a.ah(s,new A.u2())
for(p=s.length,o=e.c,l=o.b,n=0;n<s.length;s.length===p||(0,A.o)(s),++n){i=s[n]
if(!(i<l.length))return A.a(l,i)
k=l[i]
h=o.c
h===$&&A.k()
k.d2(h)
B.a.cE(l,i)}e.ig()
g=a-q
f=b-q
for(i=g;i<f;++i){if(!(i>=0&&i<l.length))return A.a(l,i)
p=l[i]
k=o.c
k===$&&A.k()
p.d2(k)}B.a.bo(l,g,f,r)
e.ha()}}
A.u_.prototype={
$1(a){var s=this.a,r=s.$ti.c.a(a).gbb()
s=s.c.c
s===$&&A.k()
return r===s},
$S(){return this.a.$ti.h("r(1)")}}
A.u0.prototype={
$2(a,b){A.q(a)
return B.c.aj(A.q(b),a)},
$S:9}
A.u1.prototype={
$1(a){var s=this.a,r=s.$ti.c.a(a).gbb()
s=s.c.c
s===$&&A.k()
return r===s},
$S(){return this.a.$ti.h("r(1)")}}
A.u2.prototype={
$2(a,b){A.q(a)
return B.c.aj(A.q(b),a)},
$S:9}
A.l9.prototype={}
A.la.prototype={
q9(a){this.jT(a.b$)},
qa(a){this.qc(a,new A.rd(this,a))},
jS(a){var s=this.o_(a)
if(J.xd(s)){this.a.a+=" "
this.jU(s," ")}},
qc(a,b){t.O.a(b).$0()
return},
o_(a){return a.c$},
jU(a,b){var s,r,q,p,o=this,n=J.x(t.qH.a(a))
if(n.k())if(b==null||b.length===0){s=t.c5
r=n.$ti.c
do{q=n.d
s.a(q==null?r.a(q):q).af(o)}while(n.k())}else{s=n.d
if(s==null)s=n.$ti.c.a(s)
r=t.c5
r.a(s).af(o)
for(s=o.a,q=n.$ti.c;n.k();){s.a+=b
p=n.d
r.a(p==null?q.a(p):p).af(o)}}},
jT(a){return this.jU(a,null)}}
A.rd.prototype={
$0(){var s,r,q,p,o=this.a,n=o.a
n.a+="<"
s=this.b
r=s.b
r.af(o)
o.jS(s)
q=s.b$
s=q.a.length===0&&s.a
p=n.a
if(s)n.a=p+"/>"
else{n.a=p+">"
o.jT(q)
n.a+="</"
r.af(o)
n.a+=">"}},
$S:0}
A.mq.prototype={}
A.kQ.prototype={
iD(a,b,c,d){t.D3.a(a)
this.m4(a,b,c)
this.m_(a,b,c)
this.m5(a,b,c)},
nL(a){return this.iD(a,null,null,null)},
ff(a,b){var s=this.x,r=s.length
if(r!==0)throw A.e(A.ET(B.a.gD(s).e,a,b))
s=this.as
if(!s)throw A.e(A.ft("Expected a single root element",a,b))},
aO(){return this.ff(null,null)},
o9(a){return this.ff(null,a)},
m4(a,b,c){var s,r,q,p=this
A:{if(a instanceof A.bH){for(s=a.f,r=J.ae(s),q=r.gu(s);q.k();)p.l6(q.gn())
p.er(a,b,c)
for(q=r.gu(s);q.k();)p.er(q.gn(),b,c)
if(a.r)for(s=r.gu(s);s.k();)p.ie(s.gn())
break A}if(a instanceof A.c_){p.er(a,b,c)
s=p.x
if(s.length!==0)for(s=J.x(B.a.gD(s).f);s.k();)p.ie(s.gn())}}},
l6(a){var s,r
if(a.a==="xmlns"){s=this.y.aY(null,new A.qH())
r=a.b
J.by(s,r.length===0?null:r)}else{if(a.x$==null)a.dS()
if(a.w$==="xmlns"){s=this.y.aY(a.gjk(),new A.qI())
r=a.b
J.by(s,r.length===0?null:r)}}},
ie(a){var s
if(a.a==="xmlns"){s=this.y.i(0,null)
s.toString
J.xg(s)}else{if(a.x$==null)a.dS()
if(a.w$==="xmlns"){s=this.y.i(0,a.gjk())
s.toString
J.xg(s)}}},
er(a,b,c){var s,r,q
t.Dw.a(a)
if(a.x$==null)a.dS()
s=a.w$
if(s==="xml")r="http://www.w3.org/XML/1998/namespace"
else if(s==="xmlns"||a.gbl()==="xmlns")r="http://www.w3.org/2000/xmlns/"
else{q=this.y.i(0,s)
q=q==null?null:A.DL(q,t.x)
r=q}if(r!=null)a.y$=r},
m_(a,b,c){var s=this
if(s.x.length!==0)return
A:{if(a instanceof A.cb){if(s.z)throw A.e(A.ft("Expected at most one XML declaration",b,c))
else if(s.Q||s.as)throw A.e(A.ft("Unexpected XML declaration",b,c))
s.z=!0
break A}if(a instanceof A.cc){if(s.Q)throw A.e(A.ft("Expected at most one doctype declaration",b,c))
else if(s.as)throw A.e(A.ft("Unexpected doctype declaration",b,c))
s.Q=!0
break A}if(a instanceof A.bH){if(s.as)throw A.e(A.ft("Unexpected root element",b,c))
s.as=!0}}},
m5(a,b,c){var s,r
A:{if(a instanceof A.bH){if(!a.r)B.a.j(this.x,a)
break A}if(a instanceof A.c_){s=this.x
if(s.length===0)throw A.e(A.A5(a.e,b,c))
else{r=a.e
if(B.a.gD(s).e!==r)throw A.e(A.A4(B.a.gD(s).e,r,b,c))}s=this.x
r=s.length
if(r!==0){if(0>=r)return A.a(s,-1)
s.pop()}}}}}
A.qH.prototype={
$0(){return A.d([],t.yH)},
$S:54}
A.qI.prototype={
$0(){return A.d([],t.yH)},
$S:54}
A.r3.prototype={}
A.r4.prototype={}
A.dj.prototype={
gjk(){if(this.x$==null)this.dS()
var s=this.x$
s.toString
return s},
dS(){var s=A.BN(this.gbl())
this.w$=s.b
this.x$=s.a}}
A.l2.prototype={}
A.kZ.prototype={
M(a){var s,r=new A.as("")
B.a.a_(t.sV.a(a),new A.m8(t.ro.a(new A.e8(r.gef(),t.DQ)),this.a).gjR())
s=r.a
return s.charCodeAt(0)==0?s:s}}
A.m8.prototype={
fL(a){var s=this.a,r=s.$ti.c
r.a("<![CDATA[")
s=s.a
s.$1("<![CDATA[")
s.$1(r.a(a.e))
s.$1(r.a("]]>"))},
fM(a){var s=this.a,r=s.$ti.c
r.a("<!--")
s=s.a
s.$1("<!--")
s.$1(r.a(a.e))
s.$1(r.a("-->"))},
fN(a){var s=this.a,r=s.$ti.c
r.a("<?xml")
s=s.a
s.$1("<?xml")
this.iA(a.e)
s.$1(r.a("?>"))},
fO(a){var s,r,q=this.a,p=q.$ti.c
p.a("<!DOCTYPE")
q=q.a
q.$1("<!DOCTYPE")
p.a(" ")
q.$1(" ")
q.$1(p.a(a.e))
s=a.f
if(s!=null){q.$1(" ")
q.$1(p.a(s.p(0)))}r=a.r
if(r!=null){q.$1(" ")
q.$1(p.a("["))
q.$1(p.a(r))
q.$1(p.a("]"))}q.$1(p.a(">"))},
fP(a){var s=this.a,r=s.$ti.c
r.a("</")
s=s.a
s.$1("</")
s.$1(r.a(a.e))
s.$1(r.a(">"))},
fQ(a){var s,r=this.a,q=r.$ti.c
q.a("<?")
r=r.a
r.$1("<?")
r.$1(q.a(a.e))
s=a.f
if(s.length!==0){r.$1(q.a(" "))
r.$1(q.a(s))}r.$1(q.a("?>"))},
fR(a){var s=this.a,r=s.$ti.c
r.a("<")
s=s.a
s.$1("<")
s.$1(r.a(a.e))
this.iA(a.f)
if(a.r)s.$1(r.a("/>"))
else s.$1(r.a(">"))},
fS(a){var s=this.a,r=s.$ti.c.a(A.cT(a.gY(),$.yN(),t.A.a(t.I.a(A.Bo())),null))
s.a.$1(r)},
iA(a){var s,r,q,p,o,n,m,l
for(s=J.x(t.o0.a(a)),r=this.a,q=r.$ti.c,p=this.b;s.k();){o=s.gn()
q.a(" ")
n=r.a
n.$1(" ")
n.$1(q.a(o.a))
n.$1(q.a("="))
m=o.b
o=o.c
l=o.c
n.$1(q.a(l+p.iZ(m,o)+l))}},
$ibd:1}
A.mr.prototype={}
A.me.prototype={
fL(a){return this.bR(new A.i2(a.e,null),a)},
fM(a){return this.bR(new A.kS(a.e,null),a)},
fN(a){var s=this.iS(a.e),r=A.r7(A.d([],t.bd),t.kx),q=new A.kU(r,null)
t.CO.a(B.Y)
r.c!==$&&A.G()
r.c=q
r.d!==$&&A.G()
r.d=B.Y
r.F(0,s)
return this.bR(q,a)},
fO(a){return this.bR(new A.kX(a.e,a.f,a.r,null),a)},
fP(a){var s,r,q,p,o=this.b
if(o==null)throw A.e(A.A5(a.e,a.r$,a.e$))
s=o.b.a
r=a.e
q=a.r$
p=a.e$
if(s!==r)A.l(A.A4(s,r,q,p))
o.a=o.b$.a.length!==0
s=A.ES(o)
this.b=s
if(s==null)this.bR(o,a.d$)},
fQ(a){return this.bR(new A.l7(a.e,a.f,null),a)},
fR(a){var s,r,q,p,o=this,n=a.y$,m=o.iS(a.f)
n=A.A3(a.e,n)
s=A.r7(A.d([],t.ha),t.D)
r=A.r7(A.d([],t.bd),t.kx)
q=t.CO
q.a(B.Y)
r.c!==$&&A.G()
p=r.c=new A.dQ(!0,n,s,r,null)
r.d!==$&&A.G()
r.d=B.Y
r.F(0,m)
q.a(B.bm)
s.c!==$&&A.G()
s.c=p
s.d!==$&&A.G()
s.d=B.bm
s.F(0,B.aY)
if(a.r)o.bR(p,a)
else{n=o.b
if(n!=null)n.b$.j(0,p)
o.b=p}},
fS(a){return this.bR(new A.fu(a.gY(),null),a)},
bR(a,b){var s,r=this.b
if(r==null){r=this.a
s=r.$ti.c.a(A.d([a],t.ha))
r.a.$1(s)}else r.b$.j(0,a)},
iS(a){return J.xf(t.do.a(a),new A.tZ(),t.kx)},
$ibd:1}
A.tZ.prototype={
$1(a){t.bN.a(a)
return new A.dh(A.A3(a.a,a.y$),a.b,a.c,null)},
$S:172}
A.ms.prototype={}
A.ao.prototype={
p(a){return new A.kZ(B.a7).M(A.d([this],t.wS))}}
A.m9.prototype={}
A.ma.prototype={}
A.mb.prototype={}
A.cz.prototype={
af(a){return a.fL(this)},
gO(a){return A.bt(B.Z,this.e,B.i,B.i)},
H(a,b){if(b==null)return!1
return b instanceof A.cz&&b.e===this.e}}
A.cA.prototype={
af(a){return a.fM(this)},
gO(a){return A.bt(B.a1,this.e,B.i,B.i)},
H(a,b){if(b==null)return!1
return b instanceof A.cA&&b.e===this.e}}
A.cb.prototype={
af(a){return a.fN(this)},
gO(a){return A.bt(B.al,B.R.j5(this.e),B.i,B.i)},
H(a,b){if(b==null)return!1
return b instanceof A.cb&&B.R.j_(b.e,this.e)}}
A.cc.prototype={
af(a){return a.fO(this)},
gO(a){return A.bt(B.am,this.e,this.f,this.r)},
H(a,b){if(b==null)return!1
return b instanceof A.cc&&this.e===b.e&&J.H(this.f,b.f)&&this.r==b.r}}
A.c_.prototype={
af(a){return a.fP(this)},
gO(a){return A.bt(B.O,this.e,B.i,B.i)},
H(a,b){if(b==null)return!1
return b instanceof A.c_&&b.e===this.e},
gbl(){return this.e}}
A.m5.prototype={}
A.cB.prototype={
af(a){return a.fQ(this)},
gO(a){return A.bt(B.a_,this.f,this.e,B.i)},
H(a,b){if(b==null)return!1
return b instanceof A.cB&&b.e===this.e&&b.f===this.f}}
A.bH.prototype={
af(a){return a.fR(this)},
gO(a){return A.bt(B.O,this.e,this.r,B.R.j5(this.f))},
H(a,b){if(b==null)return!1
return b instanceof A.bH&&b.e===this.e&&b.r===this.r&&B.R.j_(b.f,this.f)},
gbl(){return this.e}}
A.mo.prototype={}
A.ey.prototype={
gY(){var s,r=this,q=r.r
if(q===$){s=r.f.a3(A.fV(r.e))
r.r!==$&&A.bp()
r.r=s
q=s}return q},
af(a){return a.fS(this)},
gO(a){return A.bt(B.a0,this.gY(),B.i,B.i)},
H(a,b){if(b==null)return!1
return b instanceof A.ey&&b.gY()===this.gY()},
$ii5:1}
A.l_.prototype={
gu(a){var s=new A.kQ(!0,!1,!0,!1,!1,!1,!0,!1,A.d([],t.mJ),A.w(t.x,t.iP))
return new A.hG($.CR().i(0,this.b),this.a,s.gnK(),new A.qL(),s.gfe(),t.D_)}}
A.qL.prototype={
$1(a){throw A.e(A.ft(a.e,a.a,a.b))},
$S:173}
A.l0.prototype={
p6(){var s=this,r=s.go6(),q=s.gkc(),p=s.goZ(),o=s.ge_(),n=s.go4(),m=s.goe(),l=s.gjx(),k=s.goA()
return A.cX(A.d([new A.F(r,B.e,r,t.dE),new A.F(q,B.e,q,t.xg),new A.F(p,B.e,p,t.BY),new A.F(o,B.e,o,t.lf),new A.F(n,B.e,n,t.ft),new A.F(m,B.e,m,t.yn),new A.F(l,B.e,l,t.ih),new A.F(k,B.e,k,t.xy)],t.i3),A.IE(),t.D3)},
o7(){return A.el(new A.fq("<",1),new A.qS(this),!1,t.N,t.oO)},
kd(){var s=this.gbm(),r=t.h,q=this.gc6(),p=this.gcK(),o=t.N,n=t.o0
return A.zJ(A.BL(A.a9("<"),new A.F(s,B.e,s,r),new A.F(q,B.e,q,t.g4),new A.F(p,B.e,p,r),A.cX(A.d([A.a9(">"),A.a9("/>")],t.fb),A.IF(),o),o,o,n,o,o),new A.r1(),o,o,n,o,o,t.j3)},
nZ(){var s=this.gnO()
return A.xB(new A.F(s,B.e,s,t.k_),0,9007199254740991,t.bN)},
nP(){var s=this,r=s.gcJ(),q=t.h,p=s.gbm(),o=s.gnQ(),n=t.N,m=t.R
return A.eq(A.cn(new A.F(r,B.e,r,q),new A.F(p,B.e,p,q),new A.F(o,B.e,o,t.Q),n,n,m),new A.qQ(s),n,n,m,t.bN)},
nR(){var s=this.gcK(),r=t.h,q=this.gc5(),p=t.N,o=t.R
return new A.cv(B.hc,A.p2(A.wX(new A.F(s,B.e,s,r),A.a9("="),new A.F(s,B.e,s,r),new A.F(q,B.e,q,t.Q),p,p,p,o),new A.qM(),p,p,p,o,o),t.cd)},
nS(){var s=this.gnT(),r=t.Q,q=this.gnX(),p=this.gnV()
return A.cX(A.d([new A.F(s,B.e,s,r),new A.F(q,B.e,q,r),new A.F(p,B.e,p,r)],t.zL),null,t.R)},
nU(){var s=t.N
return A.eq(A.cn(A.a9('"'),new A.fq('"',0),A.a9('"'),s,s,s),new A.qN(),s,s,s,t.R)},
nY(){var s=t.N
return A.eq(A.cn(A.a9("'"),new A.fq("'",0),A.a9("'"),s,s,s),new A.qP(),s,s,s,t.R)},
nW(){var s=this.gbm()
return A.el(new A.F(s,B.e,s,t.h),new A.qO(),!1,t.N,t.R)},
p_(){var s=this.gbm(),r=t.h,q=this.gcK(),p=t.N
return A.p2(A.wX(A.a9("</"),new A.F(s,B.e,s,r),new A.F(q,B.e,q,r),A.a9(">"),p,p,p,p),new A.qZ(),p,p,p,p,t.lX)},
ob(){var s=A.a9("<!--"),r=A.c8(B.y,"input expected",!1),q=t.N
return A.eq(A.cn(s,new A.dD('"-->" expected',new A.bO(A.a9("-->"),0,9007199254740991,r,t.v3)),A.a9("-->"),q,q,q),new A.qT(),q,q,q,t.vq)},
o5(){var s=A.a9("<![CDATA["),r=A.c8(B.y,"input expected",!1),q=t.N
return A.eq(A.cn(s,new A.dD('"]]>" expected',new A.bO(A.a9("]]>"),0,9007199254740991,r,t.v3)),A.a9("]]>"),q,q,q),new A.qR(),q,q,q,t.s5)},
of(){var s=this.gc6(),r=this.gcK(),q=t.N,p=t.o0
return A.p2(A.wX(A.a9("<?xml"),new A.F(s,B.e,s,t.g4),new A.F(r,B.e,r,t.h),A.a9("?>"),q,p,q,q),new A.qU(),q,p,q,q,t.ow)},
pz(){var s=A.a9("<?"),r=this.gbm(),q=t.h,p=this.gcJ(),o=A.c8(B.y,"input expected",!1),n=t.N
return A.p2(A.wX(s,new A.F(r,B.e,r,q),new A.cv("",A.Er(new A.hL(new A.F(p,B.e,p,q),new A.dD('"?>" expected',new A.bO(A.a9("?>"),0,9007199254740991,o,t.v3)),t.j5),new A.r_(),n,n,n),t.kf),A.a9("?>"),n,n,n,n),new A.r0(),n,n,n,n,t.lw)},
oB(){var s=this,r=s.gcJ(),q=t.h,p=s.gbm(),o=s.goI(),n=s.gcK(),m=s.goO(),l=t.N
return A.Es(new A.hP(A.a9("<!DOCTYPE"),new A.F(r,B.e,r,q),new A.F(p,B.e,p,q),new A.cv(null,A.zO(new A.F(o,B.e,o,t.e5),null,new A.F(r,B.e,r,t.go),t.v6),t.uA),new A.F(n,B.e,n,q),new A.cv(null,new A.F(m,B.e,m,q),t.ww),new A.F(n,B.e,n,q),A.a9(">"),t.sW),new A.qY(),l,l,l,t.ak,l,t.x,l,l,t.i7)},
oJ(){var s=this.goM(),r=t.e5,q=this.goK()
return A.cX(A.d([new A.F(s,B.e,s,r),new A.F(q,B.e,q,r)],t.BB),null,t.v6)},
oN(){var s=this.gcJ(),r=this.gc5(),q=t.N,p=t.R
return A.eq(A.cn(A.a9("SYSTEM"),new A.F(s,B.e,s,t.h),new A.F(r,B.e,r,t.Q),q,q,p),new A.qW(),q,q,p,t.v6)},
oL(){var s=this.gcJ(),r=t.h,q=this.gc5(),p=t.Q,o=t.N,n=t.R
return A.zJ(A.BL(A.a9("PUBLIC"),new A.F(s,B.e,s,r),new A.F(q,B.e,q,p),new A.F(s,B.e,s,r),new A.F(q,B.e,q,p),o,o,n,o,n),new A.qV(),o,o,n,o,n,t.v6)},
oP(){var s=this,r=A.a9("["),q=s.goE(),p=t.iF,o=s.goC(),n=s.goG(),m=s.goQ(),l=s.gjx(),k=s.ge_(),j=s.goS()
p=A.cX(A.d([new A.F(q,B.e,q,p),new A.F(o,B.e,o,p),new A.F(n,B.e,n,p),new A.F(m,B.e,m,p),new A.F(l,B.e,l,t.ih),new A.F(k,B.e,k,t.lf),new A.F(j,B.e,j,p),A.c8(B.y,"input expected",!1)],t.C),null,t.z)
j=t.N
return A.eq(A.cn(r,new A.dD('"]" expected',new A.bO(A.a9("]"),0,9007199254740991,p,t.vy)),A.a9("]"),j,j,j),new A.qX(),j,j,j,j)},
oF(){var s=A.a9("<!ELEMENT"),r=this.gbm(),q=this.gc5()
q=A.cX(A.d([new A.F(r,B.e,r,t.h),new A.F(q,B.e,q,t.Q),A.c8(B.y,"input expected",!1)],t.Di),null,t.K)
r=t.N
return A.cn(s,new A.bO(A.a9(">"),0,9007199254740991,q,t.lZ),A.a9(">"),r,t.lC,r)},
oD(){var s=A.a9("<!ATTLIST"),r=this.gbm(),q=this.gc5()
q=A.cX(A.d([new A.F(r,B.e,r,t.h),new A.F(q,B.e,q,t.Q),A.c8(B.y,"input expected",!1)],t.Di),null,t.K)
r=t.N
return A.cn(s,new A.bO(A.a9(">"),0,9007199254740991,q,t.lZ),A.a9(">"),r,t.lC,r)},
oH(){var s=A.a9("<!ENTITY"),r=this.gbm(),q=this.gc5()
q=A.cX(A.d([new A.F(r,B.e,r,t.h),new A.F(q,B.e,q,t.Q),A.c8(B.y,"input expected",!1)],t.Di),null,t.K)
r=t.N
return A.cn(s,new A.bO(A.a9(">"),0,9007199254740991,q,t.lZ),A.a9(">"),r,t.lC,r)},
oR(){var s=A.a9("<!NOTATION"),r=this.gbm(),q=this.gc5()
q=A.cX(A.d([new A.F(r,B.e,r,t.h),new A.F(q,B.e,q,t.Q),A.c8(B.y,"input expected",!1)],t.Di),null,t.K)
r=t.N
return A.cn(s,new A.bO(A.a9(">"),0,9007199254740991,q,t.lZ),A.a9(">"),r,t.lC,r)},
oT(){var s=this.gbm(),r=t.N
return A.cn(A.a9("%"),new A.F(s,B.e,s,t.h),A.a9(";"),r,r,r)},
ka(){var s="whitespace expected"
return A.zK(A.c8(B.as,s,!1),1,9007199254740991,s)},
kb(){var s="whitespace expected"
return A.zK(A.c8(B.as,s,!1),0,9007199254740991,s)},
pr(){return new A.l4("name expected")}}
A.qS.prototype={
$1(a){var s=null
return new A.ey(A.n(a),this.a.a,s,s,s,s)},
$S:189}
A.r1.prototype={
$5(a,b,c,d,e){var s=null
A.n(a)
A.n(b)
t.o0.a(c)
A.n(d)
return new A.bH(b,c,A.n(e)==="/>",s,s,s,s,s,s,s)},
$S:190}
A.qQ.prototype={
$3(a,b,c){var s=null
A.n(a)
A.n(b)
t.R.a(c)
return new A.aV(b,this.a.a.a3(c.a),c.b,s,s,s,s)},
$S:191}
A.qM.prototype={
$4(a,b,c,d){A.n(a)
A.n(b)
A.n(c)
return t.R.a(d)},
$S:192}
A.qN.prototype={
$3(a,b,c){A.n(a)
A.n(b)
A.n(c)
return new A.m(A.BD(A.fV(b)),B.ak)},
$S:65}
A.qP.prototype={
$3(a,b,c){A.n(a)
A.n(b)
A.n(c)
return new A.m(A.BD(A.fV(b)),B.ih)},
$S:65}
A.qO.prototype={
$1(a){return new A.m(A.n(a),B.ak)},
$S:194}
A.qZ.prototype={
$4(a,b,c,d){var s=null
A.n(a)
A.n(b)
A.n(c)
A.n(d)
return new A.c_(b,s,s,s,s,s,s,s)},
$S:195}
A.qT.prototype={
$3(a,b,c){var s=null
A.n(a)
A.n(b)
A.n(c)
return new A.cA(A.fV(b),s,s,s,s)},
$S:196}
A.qR.prototype={
$3(a,b,c){var s=null
A.n(a)
A.n(b)
A.n(c)
return new A.cz(A.fV(b),s,s,s,s)},
$S:197}
A.qU.prototype={
$4(a,b,c,d){var s=null
A.n(a)
t.o0.a(b)
A.n(c)
A.n(d)
return new A.cb(b,s,s,s,s)},
$S:198}
A.r_.prototype={
$2(a,b){A.n(a)
return A.fV(A.n(b))},
$S:199}
A.r0.prototype={
$4(a,b,c,d){var s=null
A.n(a)
A.n(b)
A.n(c)
A.n(d)
return new A.cB(b,c,s,s,s,s)},
$S:200}
A.qY.prototype={
$8(a,b,c,d,e,f,g,h){var s=null
A.n(a)
A.n(b)
A.n(c)
t.ak.a(d)
A.n(e)
A.b6(f)
A.n(g)
A.n(h)
return new A.cc(c,d,f,s,s,s,s)},
$S:201}
A.qW.prototype={
$3(a,b,c){A.n(a)
A.n(b)
t.R.a(c)
return new A.bg(null,null,c.a,c.b)},
$S:202}
A.qV.prototype={
$5(a,b,c,d,e){var s
A.n(a)
A.n(b)
s=t.R
s.a(c)
A.n(d)
s.a(e)
return new A.bg(c.a,c.b,e.a,e.b)},
$S:203}
A.qX.prototype={
$3(a,b,c){A.n(a)
A.n(b)
A.n(c)
return A.fV(b)},
$S:204}
A.vU.prototype={
$1(a){var s=new A.l0(t.hS.a(a)).gp5()
return A.Jr(new A.F(s,B.e,s,t.oq),t.D3)},
$S:205}
A.e8.prototype={$ibd:1}
A.aV.prototype={
gO(a){return A.bt(this.a,this.b,this.c,B.i)},
H(a,b){if(b==null)return!1
return b instanceof A.aV&&b.a===this.a&&b.b===this.b&&b.c===this.c},
gbl(){return this.a}}
A.m6.prototype={}
A.m7.prototype={}
A.ex.prototype={
q8(a){return t.D3.a(a).af(this)},
fL(a){},
fM(a){},
fN(a){},
fO(a){},
fP(a){},
fQ(a){},
fR(a){},
fS(a){}};(function aliases(){var s=J.dH.prototype
s.kn=s.p
s=A.bN.prototype
s.kj=s.jb
s.kk=s.jc
s.km=s.je
s.kl=s.jd
s=A.bl.prototype
s.ko=s.bL
s.kp=s.bv
s=A.z.prototype
s.h3=s.N
s=A.h4.prototype
s.ki=s.pb
s=A.cK.prototype
s.h1=s.p
s=A.v.prototype
s.bY=s.bc
s.cg=s.p
s=A.cp.prototype
s.cf=s.p
s=A.b5.prototype
s.h2=s.bc})();(function installTearOffs(){var s=hunkHelpers._static_2,r=hunkHelpers._instance_1i,q=hunkHelpers._static_0,p=hunkHelpers._static_1,o=hunkHelpers._instance_1u,n=hunkHelpers.installInstanceTearOff,m=hunkHelpers._instance_2u,l=hunkHelpers._instance_0u,k=hunkHelpers.installStaticTearOff
s(J,"GE","DO",56)
r(J.p.prototype,"gnG","F",13)
r(A.ig.prototype,"gdT","j",38)
r(A.ce.prototype,"gdT","j",38)
q(A,"GS","Ee",4)
p(A,"GT","GZ",6)
o(A.a8.prototype,"giR","S",28)
o(A.b8.prototype,"giR","S",28)
o(A.d5.prototype,"gpg","ph",5)
p(A,"I3","F0",31)
p(A,"I4","F1",31)
p(A,"I5","F2",31)
q(A,"Bh","HB",0)
p(A,"I6","H2",27)
s(A,"I7","H4",15)
q(A,"Bg","H3",0)
n(A.ie.prototype,"god",0,1,function(){return[null]},["$2","$1"],["e0","d_"],210,0,0)
m(A.U.prototype,"ghn","ll",15)
var j
o(j=A.eI.prototype,"gl1","bL",13)
m(j,"gl4","bv",15)
l(j,"glj","cO",0)
l(j=A.ez.prototype,"geR","cp",0)
l(j,"geS","cq",0)
l(j=A.bl.prototype,"geR","cp",0)
l(j,"geS","cq",0)
l(A.fy.prototype,"gi1","mO",0)
o(j=A.cj.prototype,"gmI","mJ",13)
m(j,"gmM","mN",15)
l(j,"gmK","mL",0)
l(j=A.fz.prototype,"geR","cp",0)
l(j,"geS","cq",0)
o(j,"glX","lY",13)
m(j,"gm2","m3",209)
l(j,"gm0","m1",0)
s(A,"Ie","Gf",52)
p(A,"If","Gg",60)
s(A,"Id","DV",56)
r(A.cf.prototype,"giQ","q",28)
p(A,"Ik","Gh",62)
r(j=A.ic.prototype,"gdT","j",13)
l(j,"gfe","aO",0)
p(A,"Io","IQ",60)
s(A,"In","IP",52)
p(A,"Bl","F8",2)
p(A,"Im","EO",11)
o(A.as.prototype,"gef","cG",13)
n(A.lk.prototype,"go3",0,5,null,["$5"],["fd"],188,0,0)
p(A,"J7","DP",211)
o(A.lB.prototype,"gef","cG",146)
m(A.k2.prototype,"gmm","mn",84)
p(A,"Jk","Eb",212)
p(A,"BU","IN",67)
p(A,"Ib","H5",59)
o(j=A.hg.prototype,"gq3","ag",41)
o(j,"gp8","j1",34)
o(j,"gq4","dk",41)
o(j,"gh_","b2",30)
p(A,"IO","ze",213)
p(A,"Bo","HN",6)
p(A,"Is","Hz",6)
p(A,"Ir","Gk",6)
n(j=A.kQ.prototype,"gnK",0,1,null,["$4$buffer$start$stop","$1"],["iD","nL"],169,0,0)
n(j,"gfe",0,0,null,["$2$buffer$position","$0","$1$position"],["ff","aO","o9"],170,0,0)
l(j=A.l0.prototype,"gp5","p6",174)
l(j,"go6","o7",175)
l(j,"gkc","kd",176)
l(j,"gc6","nZ",177)
l(j,"gnO","nP",178)
l(j,"gnQ","nR",17)
l(j,"gc5","nS",17)
l(j,"gnT","nU",17)
l(j,"gnX","nY",17)
l(j,"gnV","nW",17)
l(j,"goZ","p_",180)
l(j,"ge_","ob",181)
l(j,"go4","o5",182)
l(j,"goe","of",183)
l(j,"gjx","pz",184)
l(j,"goA","oB",185)
l(j,"goI","oJ",33)
l(j,"goM","oN",33)
l(j,"goK","oL",33)
l(j,"goO","oP",24)
l(j,"goE","oF",19)
l(j,"goC","oD",19)
l(j,"goG","oH",19)
l(j,"goQ","oR",19)
l(j,"goS","oT",19)
l(j,"gcJ","ka",24)
l(j,"gcK","kb",24)
l(j,"gbm","pr",24)
o(A.ex.prototype,"gjR","q8",206)
k(A,"BB",2,null,["$1$2","$2"],["BC",function(a,b){return A.BC(a,b,t.E)}],214,1)
s(A,"IF","Jt",37)
s(A,"IG","Ju",37)
s(A,"IE","Js",37)})();(function inheritance(){var s=hunkHelpers.mixin,r=hunkHelpers.inherit,q=hunkHelpers.inheritMany
r(A.A,null)
q(A.A,[A.xr,J.jP,A.hK,J.b0,A.ig,A.ce,A.i,A.h7,A.bC,A.R,A.aC,A.z,A.pc,A.Q,A.hw,A.bZ,A.he,A.hV,A.hR,A.hc,A.i1,A.y,A.aO,A.bP,A.hU,A.ad,A.f1,A.dq,A.cN,A.ql,A.oG,A.hd,A.iT,A.oc,A.ej,A.d9,A.d8,A.d5,A.fB,A.b_,A.fn,A.lK,A.rW,A.lQ,A.cx,A.lw,A.lN,A.tQ,A.lo,A.lq,A.iq,A.W,A.aZ,A.ie,A.dp,A.U,A.lp,A.an,A.kA,A.eI,A.ia,A.bl,A.lm,A.dl,A.lt,A.c2,A.fy,A.cj,A.rp,A.io,A.lA,A.c1,A.iv,A.cY,A.bj,A.rR,A.jr,A.to,A.tX,A.dX,A.e9,A.ea,A.t5,A.kf,A.hT,A.t6,A.K,A.am,A.az,A.lM,A.kz,A.fi,A.as,A.iZ,A.qp,A.ci,A.jF,A.oF,A.jD,A.aX,A.mS,A.cM,A.n_,A.mM,A.jI,A.od,A.lz,A.t4,A.fh,A.p_,A.qG,A.lT,A.qD,A.rk,A.ri,A.hf,A.i7,A.lc,A.rg,A.nC,A.jM,A.lb,A.i8,A.rD,A.rs,A.xQ,A.rx,A.rw,A.rz,A.ry,A.rB,A.rA,A.rC,A.rE,A.rt,A.eJ,A.re,A.mF,A.mG,A.t0,A.n0,A.jN,A.pd,A.nB,A.jz,A.k6,A.fx,A.fb,A.jp,A.lB,A.ih,A.lI,A.d0,A.jA,A.n5,A.jB,A.dg,A.o6,A.b9,A.lL,A.ho,A.kv,A.k1,A.k0,A.oy,A.en,A.c9,A.mH,A.hx,A.lu,A.ew,A.cu,A.oD,A.qj,A.oW,A.n8,A.bF,A.fl,A.mI,A.k8,A.lE,A.kt,A.jH,A.jl,A.eE,A.kw,A.fj,A.fo,A.kG,A.kh,A.kF,A.i_,A.bf,A.na,A.qt,A.t1,A.pM,A.k2,A.ba,A.pY,A.da,A.aE,A.aQ,A.kg,A.pJ,A.fc,A.bu,A.qx,A.it,A.bL,A.f6,A.tT,A.hW,A.kL,A.cL,A.qg,A.mT,A.tk,A.ng,A.em,A.hg,A.bG,A.nj,A.eK,A.lD,A.kl,A.hq,A.lS,A.fK,A.bk,A.d7,A.og,A.cP,A.fA,A.ib,A.oz,A.ov,A.oX,A.jx,A.rS,A.jw,A.qB,A.dB,A.h4,A.mR,A.cK,A.ki,A.v,A.cp,A.hG,A.bg,A.dR,A.r2,A.l1,A.kW,A.qJ,A.fs,A.qK,A.dS,A.di,A.r6,A.r5,A.r8,A.aM,A.rc,A.bh,A.l3,A.mg,A.kR,A.mc,A.mf,A.l9,A.mq,A.kQ,A.r3,A.r4,A.dj,A.l2,A.mr,A.ms,A.m9,A.l0,A.e8,A.m6,A.ex])
q(J.jP,[J.hj,J.hk,J.hm,J.f9,J.fa,J.f8,J.dF])
q(J.hm,[J.dH,J.p,A.dI,A.hB])
q(J.dH,[J.kk,J.dN,J.d6])
r(J.jQ,A.hK)
r(J.nL,J.p)
q(J.f8,[J.f7,J.hl])
q(A.i,[A.dT,A.I,A.ct,A.a6,A.ee,A.ev,A.dc,A.i0,A.d4,A.eC,A.ln,A.lJ,A.M,A.aI,A.jf,A.fr,A.l_])
q(A.dT,[A.e6,A.j1])
r(A.ii,A.e6)
r(A.id,A.j1)
q(A.bC,[A.ju,A.n4,A.jt,A.n1,A.jO,A.kD,A.wp,A.wr,A.rI,A.rH,A.ue,A.ud,A.ne,A.tf,A.pG,A.pE,A.pH,A.tj,A.tq,A.oe,A.tm,A.wu,A.wQ,A.wR,A.mO,A.qF,A.rl,A.rn,A.rh,A.rv,A.x2,A.nG,A.v5,A.nV,A.nU,A.nP,A.nW,A.nQ,A.nR,A.nT,A.nO,A.nN,A.nM,A.wK,A.wL,A.wM,A.uP,A.uQ,A.t_,A.rY,A.rX,A.wB,A.wC,A.wA,A.wz,A.oC,A.qe,A.n9,A.pw,A.px,A.pz,A.pp,A.pr,A.po,A.pq,A.pj,A.pk,A.pl,A.pm,A.pn,A.pA,A.pv,A.pt,A.tA,A.tB,A.tC,A.tD,A.tE,A.tF,A.tG,A.tH,A.tI,A.tw,A.tv,A.tu,A.tL,A.pe,A.pb,A.pL,A.qk,A.oT,A.oU,A.oV,A.qf,A.qr,A.qs,A.qu,A.qv,A.pP,A.pO,A.pQ,A.o3,A.o0,A.o4,A.o9,A.o8,A.qa,A.qc,A.qd,A.pZ,A.q_,A.q3,A.q7,A.oO,A.oN,A.oM,A.oR,A.vK,A.vL,A.wU,A.x_,A.uw,A.u8,A.u7,A.wg,A.wc,A.uz,A.uU,A.w9,A.uJ,A.tr,A.ur,A.w6,A.wh,A.wi,A.w0,A.vY,A.vZ,A.nD,A.v2,A.w1,A.w2,A.w4,A.w5,A.wn,A.wo,A.wm,A.wj,A.wk,A.wl,A.uG,A.wt,A.pW,A.pT,A.pV,A.pU,A.uN,A.uO,A.uM,A.wv,A.vT,A.vS,A.x1,A.vR,A.vP,A.vQ,A.vN,A.qh,A.qi,A.mX,A.mW,A.mV,A.vD,A.vz,A.vy,A.uW,A.uX,A.uY,A.nA,A.nw,A.nq,A.nr,A.ny,A.nm,A.nn,A.np,A.nl,A.nZ,A.uv,A.on,A.ol,A.ok,A.om,A.oj,A.oo,A.ou,A.op,A.oq,A.oB,A.oA,A.ox,A.ow,A.qC,A.mQ,A.mY,A.ui,A.mZ,A.um,A.un,A.x0,A.wO,A.p0,A.p1,A.p3,A.p4,A.p5,A.ua,A.ra,A.rb,A.vE,A.vF,A.vG,A.vH,A.vI,A.u_,A.u1,A.tZ,A.qL,A.qS,A.r1,A.qQ,A.qM,A.qN,A.qP,A.qO,A.qZ,A.qT,A.qR,A.qU,A.r0,A.qY,A.qW,A.qV,A.qX,A.vU])
q(A.ju,[A.rV,A.n2,A.n6,A.nX,A.wq,A.uf,A.v1,A.nf,A.tg,A.rG,A.uj,A.of,A.tp,A.qq,A.nS,A.wD,A.nc,A.wS,A.py,A.pg,A.ph,A.pi,A.mK,A.mL,A.tK,A.tJ,A.uC,A.qw,A.t2,A.t3,A.pR,A.o2,A.o_,A.o5,A.ww,A.vv,A.vM,A.qb,A.q2,A.q1,A.q4,A.q5,A.q6,A.q9,A.q0,A.wV,A.wW,A.wd,A.we,A.wf,A.wb,A.u5,A.ts,A.v7,A.vj,A.vo,A.vq,A.v9,A.vb,A.vd,A.vf,A.vh,A.vk,A.vm,A.ut,A.uE,A.uh,A.uT,A.v_,A.uI,A.vO,A.vB,A.vC,A.vx,A.vA,A.uV,A.ni,A.wY,A.nv,A.nk,A.or,A.os,A.ot,A.oh,A.mP,A.wN,A.u0,A.u2,A.r_])
r(A.bR,A.id)
q(A.R,[A.e7,A.bN,A.im,A.lx])
q(A.jt,[A.n3,A.wI,A.oY,A.rJ,A.rK,A.tR,A.uc,A.rP,A.rQ,A.rM,A.rN,A.rO,A.rL,A.nd,A.t7,A.tb,A.ta,A.t9,A.t8,A.te,A.td,A.tc,A.pF,A.pD,A.pI,A.tP,A.tO,A.rF,A.rU,A.rT,A.tM,A.tt,A.uk,A.rr,A.rq,A.uR,A.tW,A.tV,A.n7,A.mN,A.qE,A.ro,A.rm,A.rj,A.ti,A.u4,A.ru,A.rZ,A.nb,A.o7,A.wF,A.wG,A.ps,A.pu,A.tx,A.ty,A.tz,A.pN,A.o1,A.oa,A.wx,A.wy,A.vw,A.oH,A.oI,A.oK,A.oP,A.oQ,A.oS,A.qz,A.qA,A.wa,A.u6,A.v6,A.v8,A.vn,A.vp,A.vr,A.vs,A.vt,A.va,A.vc,A.ve,A.vg,A.vi,A.vl,A.us,A.uD,A.ug,A.uS,A.v0,A.uZ,A.w7,A.w8,A.w_,A.nE,A.w3,A.tU,A.pS,A.pX,A.uq,A.ux,A.nu,A.ns,A.nt,A.nx,A.nz,A.nY,A.uu,A.oi,A.uK,A.uL,A.ub,A.rd,A.qH,A.qI])
q(A.aC,[A.dG,A.de,A.jS,A.kJ,A.ku,A.lv,A.hp,A.ji,A.co,A.hY,A.kI,A.cy,A.jv])
r(A.fp,A.z)
q(A.fp,[A.bM,A.dO])
q(A.I,[A.S,A.d1,A.b2,A.cs,A.aG,A.eB,A.iu])
q(A.S,[A.eu,A.ai,A.bY,A.ly,A.il])
r(A.ec,A.ct)
r(A.hb,A.ev)
r(A.f3,A.dc)
r(A.eb,A.d4)
q(A.ad,[A.b3,A.cg,A.ch])
q(A.b3,[A.m,A.fC,A.iD,A.fD,A.eF,A.iE,A.fE,A.iF,A.iG,A.fF,A.fG,A.fH,A.dV,A.iH,A.iI,A.iJ])
q(A.cg,[A.aD,A.iK,A.iL,A.cD,A.iM,A.fI,A.iN])
q(A.ch,[A.eG,A.iO,A.iP,A.iQ,A.eH,A.iR,A.iS])
q(A.f1,[A.a8,A.b8])
q(A.cN,[A.f2,A.fJ])
q(A.f2,[A.ah,A.d3])
r(A.dE,A.jO)
r(A.hF,A.de)
q(A.kD,[A.ky,A.eY])
q(A.bN,[A.hn,A.ei,A.ir])
r(A.fe,A.dI)
q(A.hB,[A.ka,A.bs])
q(A.bs,[A.iz,A.iB])
r(A.iA,A.iz)
r(A.dJ,A.iA)
r(A.iC,A.iB)
r(A.bX,A.iC)
q(A.dJ,[A.hy,A.hz])
q(A.bX,[A.kb,A.hA,A.kc,A.hC,A.hD,A.hE,A.dK])
r(A.fL,A.lv)
r(A.cd,A.ie)
q(A.an,[A.et,A.iU,A.ij,A.ix,A.ik])
r(A.cO,A.eI)
r(A.dU,A.iU)
q(A.bl,[A.ez,A.fz])
r(A.c3,A.lm)
q(A.dl,[A.dk,A.fw])
r(A.iy,A.cO)
r(A.iw,A.ik)
r(A.ip,A.im)
r(A.cf,A.fJ)
r(A.is,A.cf)
q(A.cY,[A.ed,A.jm,A.jT])
q(A.ed,[A.jg,A.jY,A.kN])
q(A.bj,[A.lP,A.lO,A.jo,A.jn,A.jW,A.jV,A.kO,A.hZ,A.jJ,A.kZ])
q(A.lP,[A.jh,A.k_])
q(A.lO,[A.h3,A.jZ])
q(A.jr,[A.ic,A.jK])
r(A.jU,A.hp)
r(A.tn,A.to)
r(A.ob,A.kA)
q(A.co,[A.dM,A.hh])
r(A.ls,A.iZ)
q(A.t5,[A.cZ,A.bI,A.i6,A.h6,A.h0,A.cq,A.bE,A.ha,A.h_,A.p8,A.aL,A.c0])
q(A.cM,[A.jq,A.rf,A.hr,A.pf,A.db])
q(A.hf,[A.ld,A.jG])
q(A.rg,[A.th,A.u3])
r(A.lk,A.rD)
r(A.cW,A.K)
q(A.cW,[A.lf,A.lg,A.lh,A.li,A.lj,A.ll,A.dy,A.eW,A.h2,A.eX])
r(A.h1,A.dy)
q(A.jN,[A.nF,A.bD])
r(A.h9,A.fx)
q(A.jp,[A.lC,A.eZ])
r(A.lF,A.jJ)
r(A.lH,A.jK)
r(A.lG,A.lH)
q(A.cL,[A.aT,A.fd,A.c7])
r(A.p7,A.dB)
r(A.f_,A.et)
r(A.kr,A.h4)
q(A.mR,[A.ks,A.fm])
r(A.kB,A.fm)
r(A.hJ,A.cK)
q(A.hJ,[A.ag,A.P])
q(A.v,[A.F,A.b5,A.ek,A.hL,A.hM,A.hN,A.hO,A.hP,A.jC,A.dC,A.js,A.kC,A.kq,A.fq,A.l4])
q(A.b5,[A.dD,A.hv,A.cv,A.hS,A.er])
q(A.cp,[A.hQ,A.d_,A.k7,A.ke,A.aS,A.kp,A.kP])
r(A.h8,A.ek)
q(A.js,[A.fk,A.hX])
r(A.jd,A.fk)
r(A.je,A.hX)
q(A.er,[A.hs,A.hH])
r(A.bO,A.hs)
r(A.kV,A.dR)
q(A.r2,[A.r9,A.mn,A.mp,A.l5])
r(A.l6,A.mn)
r(A.l8,A.mp)
r(A.mh,A.mg)
r(A.mi,A.mh)
r(A.mj,A.mi)
r(A.mk,A.mj)
r(A.ml,A.mk)
r(A.mm,A.ml)
r(A.a_,A.mm)
q(A.a_,[A.lU,A.lW,A.lX,A.lZ,A.m_,A.m0])
r(A.lV,A.lU)
r(A.dh,A.lV)
r(A.kT,A.lW)
q(A.kT,[A.i2,A.kS,A.l7,A.fu])
r(A.lY,A.lX)
r(A.kU,A.lY)
r(A.kX,A.lZ)
r(A.kY,A.m_)
r(A.m1,A.m0)
r(A.m2,A.m1)
r(A.m3,A.m2)
r(A.m4,A.m3)
r(A.dQ,A.m4)
r(A.md,A.mc)
r(A.i3,A.md)
r(A.j0,A.i3)
r(A.i4,A.h9)
r(A.la,A.mq)
r(A.m8,A.mr)
r(A.me,A.ms)
r(A.ma,A.m9)
r(A.mb,A.ma)
r(A.ao,A.mb)
q(A.ao,[A.cz,A.cA,A.cb,A.cc,A.m5,A.cB,A.mo,A.ey])
r(A.c_,A.m5)
r(A.bH,A.mo)
r(A.m7,A.m6)
r(A.aV,A.m7)
s(A.fp,A.bP)
s(A.j1,A.z)
s(A.iz,A.z)
s(A.iA,A.aO)
s(A.iB,A.z)
s(A.iC,A.aO)
s(A.cO,A.ia)
s(A.mn,A.l1)
s(A.mp,A.l1)
s(A.lU,A.di)
s(A.lV,A.aM)
s(A.lW,A.aM)
s(A.lX,A.aM)
s(A.lY,A.fs)
s(A.lZ,A.aM)
s(A.m_,A.dS)
s(A.m0,A.di)
s(A.m1,A.aM)
s(A.m2,A.r5)
s(A.m3,A.fs)
s(A.m4,A.dS)
s(A.mg,A.qJ)
s(A.mh,A.qK)
s(A.mi,A.bh)
s(A.mj,A.l3)
s(A.mk,A.r6)
s(A.ml,A.r8)
s(A.mm,A.rc)
s(A.mc,A.bh)
s(A.md,A.l3)
s(A.mq,A.l9)
s(A.mr,A.ex)
s(A.ms,A.ex)
s(A.m9,A.l2)
s(A.ma,A.r4)
s(A.mb,A.r3)
s(A.m5,A.dj)
s(A.mo,A.dj)
s(A.m6,A.dj)
s(A.m7,A.l2)})()
var v={G:typeof self!="undefined"?self:globalThis,typeUniverse:{eC:new Map(),tR:{},eT:{},tPV:{},sEA:[]},mangledGlobalNames:{b:"int",u:"double",b4:"num",c:"String",r:"bool",az:"Null",h:"List",A:"Object",D:"Map",ar:"JSObject"},mangledNames:{},types:["~()","aE()","b(b)","aw<f6>(aE,it)","b()","r(c)","c(bW)","r(b)","c(bf)","b(b,b)","b(c)","c(c)","r()","~(A?)","u(u)","~(A,bz)","r(bf)","v<+(c,aL)>()","r(cM)","v<@>()","r(di)","h<c>()","az()","~(A?,A?)","v<c>()","~(ac)","~(ar)","~(@)","r(A?)","az(@)","~(c)","~(~())","c(b)","v<bg>()","~(u)","h<+(ac,ac,b)>(b)","az(ar)","P(P,P)","~(h<b>)","r(en)","r(aX)","~(b)","r(b,b)","~(bf,b)","r(bf)()","b(cP,cP)","bk(c)","d7(c)","~(c,A?)","aw<ax>(dP)","i<h<bF>?>(h<c>,h<r>,h<r?>)","0&()","r(A?,A?)","~(c,b)","h<c?>()","@(c)","b(@,@)","az(A,bz)","b(b,+from,letters,to(b,b,b))","D<c,A?>(c)","b(A?)","aJ<b>()","@(@)","aw<~>()","~(ho)","+(c,aL)(c,c,c)","h<b>(h<b>)","r(bu)","u(u,u)","f4()","az(~)","h<b>(+source,target(h<b>,h<b>))","~(b,b,ac,b)","@()","r(bL)","ax?(c)","+(ac,b)(b)","az(~())","b(+score,source,target(u,b,b),+score,source,target(u,b,b))","~(c,c)","r(+(b,b))","b(+(b,b),+(b,b))","bF()","b(+(b,r),+(b,r))","~(c,D<c,u>)","~(D<c,D<c,u>>,c)","bF(b,c,b?,c?,bF?)","c(D<c,u>)","am<c,u>(am<c,u>,am<c,u>)","r(ba)","c(ba)","h<b>()","h<+from,to(b,b)>()","ew?(c9)","r(bu,bu)","r(+a,b,c,d(b,b,b,b))","b(b,+a,b,c,d(b,b,b,b))","ew(c9)","c?(c,c)","~(b,u)","ax(c)","b4(b4,+from,letters,to(b,b,b))","b(aQ,aQ)","i_?()","da()","az(@,bz)","fc()","aX(aX?,aX)","b(+(b,b,aJ<c>,D<c,c>),+(b,b,aJ<c>,D<c,c>))","r(+(b,aJ<b>))","~(b,@)","r(c,b)","b(+(b,c,bE),+(b,c,bE))","~(c,h<c>)","+(b,D<c,c>)(+(b,D<c,c>))","+(b,D<c,c>)()","+(b,D<c,c>)(+(b,D<c,c>),+(b,D<c,c>))","b(aX,aX)","aw<az>()","U<@>?()","dg()","~(a_)","r(+end,layers,start(b,D<c,c>,b))","r(h<c>)","D<c,c>(h<c>)","r(@)","h<c>(c)","~(b9,c?)","aw<~>(~)","aw<an<h<b>>>(c)","an<h<b>>(an<h<b>>,u)","aw<ax>(c)","aw<~>(b,c,h<A?>)","ar()","b(b,+from,name,shape,to,type(b,c,h<b>,b,b))","b(+from,name,shape,to,type(b,c,h<b>,b,b),+from,name,shape,to,type(b,c,h<b>,b,b))","r(+from,name,shape,to,type(b,c,h<b>,b,b))","h<b>(h<b>,b)","A?(D<c,A?>)","r(D<c,A?>)","c(A?)","ac()","bk(c[b?])","az(r)","bG()","c()","aw<~>(ax)","b(c,c)","ar?()","em(c)","ib(c)","r(cL)","ac(ac)","b(+(u,b,b),+(u,b,b))","am<c,h<c>>(@,@)","+source,weight(b,u)()","b(b,+(ac,ac,b))","h<b>(bW)","r(c,c)","az(c,c[A?])","~(k9<h<b>>)","aS(c)","aS(c,c,c)","aS(b)","b(aS,aS)","r(a_)","c?(a_)","u(+(u,D<c,h<c>>?))","ax()","~(ao{buffer:c?,start:b?,stop:b?})","~({buffer:c?,position:b?})","h<c>(b)","dh(aV)","~(P)","v<ao>()","v<i5>()","v<bH>()","v<h<aV>>()","v<aV>()","D<c,c>(h<ef>,b)","v<c_>()","v<cA>()","v<cz>()","v<cb>()","v<cB>()","v<cc>()","ax(b)","c(h<b>)","~(b,b,hi,b,b)","ey(c)","bH(c,c,h<aV>,c,c)","aV(c,c,+(c,aL))","+(c,aL)(c,c,c,+(c,aL))","@(@,c)","+(c,aL)(c)","c_(c,c,c,c)","cA(c,c,c)","cz(c,c,c)","cb(c,h<aV>,c,c)","c(c,c)","cB(c,c,c,c)","cc(c,c,c,bg?,c,c?,c,c)","bg(c,c,+(c,aL))","bg(c,c,+(c,aL),c,+(c,aL))","c(c,c,c)","v<ao>(dR)","~(ao)","A?(A?)","0&(c,b?)","~(@,bz)","~(A[bz?])","fb(pB)","bu(ax)","bG(c)","0^(0^,0^)<b4>","r(r(bf))"],interceptorsByTag:null,leafTags:null,arrayRti:Symbol("$ti"),rttc:{"2;":(a,b)=>c=>c instanceof A.m&&a.b(c.a)&&b.b(c.b),"2;after,before":(a,b)=>c=>c instanceof A.fC&&a.b(c.a)&&b.b(c.b),"2;at,n":(a,b)=>c=>c instanceof A.iD&&a.b(c.a)&&b.b(c.b),"2;bytes,warnings":(a,b)=>c=>c instanceof A.fD&&a.b(c.a)&&b.b(c.b),"2;column,line":(a,b)=>c=>c instanceof A.eF&&a.b(c.a)&&b.b(c.b),"2;domains,senses":(a,b)=>c=>c instanceof A.iE&&a.b(c.a)&&b.b(c.b),"2;form,lemma":(a,b)=>c=>c instanceof A.fE&&a.b(c.a)&&b.b(c.b),"2;from,to":(a,b)=>c=>c instanceof A.iF&&a.b(c.a)&&b.b(c.b),"2;ids,words":(a,b)=>c=>c instanceof A.iG&&a.b(c.a)&&b.b(c.b),"2;links,text":(a,b)=>c=>c instanceof A.fF&&a.b(c.a)&&b.b(c.b),"2;local,prefix":(a,b)=>c=>c instanceof A.fG&&a.b(c.a)&&b.b(c.b),"2;pos,text":(a,b)=>c=>c instanceof A.fH&&a.b(c.a)&&b.b(c.b),"2;source,target":(a,b)=>c=>c instanceof A.dV&&a.b(c.a)&&b.b(c.b),"2;source,translation":(a,b)=>c=>c instanceof A.iH&&a.b(c.a)&&b.b(c.b),"2;source,weight":(a,b)=>c=>c instanceof A.iI&&a.b(c.a)&&b.b(c.b),"2;text,words":(a,b)=>c=>c instanceof A.iJ&&a.b(c.a)&&b.b(c.b),"3;":(a,b,c)=>d=>d instanceof A.aD&&a.b(d.a)&&b.b(d.b)&&c.b(d.c),"3;add,sources,text":(a,b,c)=>d=>d instanceof A.iK&&a.b(d.a)&&b.b(d.b)&&c.b(d.c),"3;analysis,name,text":(a,b,c)=>d=>d instanceof A.iL&&a.b(d.a)&&b.b(d.b)&&c.b(d.c),"3;end,layers,start":(a,b,c)=>d=>d instanceof A.cD&&a.b(d.a)&&b.b(d.b)&&c.b(d.c),"3;from,letters,to":(a,b,c)=>d=>d instanceof A.iM&&a.b(d.a)&&b.b(d.b)&&c.b(d.c),"3;name,shape,type":(a,b,c)=>d=>d instanceof A.fI&&a.b(d.a)&&b.b(d.b)&&c.b(d.c),"3;score,source,target":(a,b,c)=>d=>d instanceof A.iN&&a.b(d.a)&&b.b(d.b)&&c.b(d.c),"4;":a=>b=>b instanceof A.eG&&A.fW(a,b.a),"4;a,b,c,d":a=>b=>b instanceof A.iO&&A.fW(a,b.a),"4;map,pieces,scores,types":a=>b=>b instanceof A.iP&&A.fW(a,b.a),"5;":a=>b=>b instanceof A.iQ&&A.fW(a,b.a),"5;from,name,shape,to,type":a=>b=>b instanceof A.eH&&A.fW(a,b.a),"8;":a=>b=>b instanceof A.iR&&A.fW(a,b.a),"8;attended,down,forwarded,k,o,q,up,v":a=>b=>b instanceof A.iS&&A.fW(a,b.a)}}
A.Fw(v.typeUniverse,JSON.parse('{"d6":"dH","kk":"dH","dN":"dH","K6":"dI","hj":{"r":[],"at":[]},"hk":{"az":[],"at":[]},"hm":{"ar":[]},"dH":{"ar":[]},"p":{"h":["1"],"I":["1"],"ar":[],"i":["1"],"br":["1"]},"jQ":{"hK":[]},"nL":{"p":["1"],"h":["1"],"I":["1"],"ar":[],"i":["1"],"br":["1"]},"b0":{"a1":["1"]},"f8":{"u":[],"b4":[],"bS":["b4"]},"f7":{"u":[],"b":[],"b4":[],"bS":["b4"],"at":[]},"hl":{"u":[],"b4":[],"bS":["b4"],"at":[]},"dF":{"c":[],"bS":["c"],"kj":[],"br":["@"],"at":[]},"ig":{"xk":[]},"ce":{"xk":[]},"dT":{"i":["2"]},"h7":{"a1":["2"]},"e6":{"dT":["1","2"],"i":["2"],"i.E":"2"},"ii":{"e6":["1","2"],"dT":["1","2"],"I":["2"],"i":["2"],"i.E":"2"},"id":{"z":["2"],"h":["2"],"dT":["1","2"],"I":["2"],"i":["2"]},"bR":{"id":["1","2"],"z":["2"],"h":["2"],"dT":["1","2"],"I":["2"],"i":["2"],"z.E":"2","i.E":"2"},"e7":{"R":["3","4"],"D":["3","4"],"R.K":"3","R.V":"4"},"dG":{"aC":[]},"bM":{"z":["b"],"bP":["b"],"h":["b"],"I":["b"],"i":["b"],"z.E":"b","bP.E":"b"},"I":{"i":["1"]},"S":{"I":["1"],"i":["1"]},"eu":{"S":["1"],"I":["1"],"i":["1"],"i.E":"1","S.E":"1"},"Q":{"a1":["1"]},"ct":{"i":["2"],"i.E":"2"},"ec":{"ct":["1","2"],"I":["2"],"i":["2"],"i.E":"2"},"hw":{"a1":["2"]},"ai":{"S":["2"],"I":["2"],"i":["2"],"i.E":"2","S.E":"2"},"a6":{"i":["1"],"i.E":"1"},"bZ":{"a1":["1"]},"ee":{"i":["2"],"i.E":"2"},"he":{"a1":["2"]},"ev":{"i":["1"],"i.E":"1"},"hb":{"ev":["1"],"I":["1"],"i":["1"],"i.E":"1"},"hV":{"a1":["1"]},"dc":{"i":["1"],"i.E":"1"},"f3":{"dc":["1"],"I":["1"],"i":["1"],"i.E":"1"},"hR":{"a1":["1"]},"d1":{"I":["1"],"i":["1"],"i.E":"1"},"hc":{"a1":["1"]},"i0":{"i":["1"],"i.E":"1"},"i1":{"a1":["1"]},"d4":{"i":["+(b,1)"],"i.E":"+(b,1)"},"eb":{"d4":["1"],"I":["+(b,1)"],"i":["+(b,1)"],"i.E":"+(b,1)"},"y":{"a1":["+(b,1)"]},"fp":{"z":["1"],"bP":["1"],"h":["1"],"I":["1"],"i":["1"]},"bY":{"S":["1"],"I":["1"],"i":["1"],"i.E":"1","S.E":"1"},"m":{"b3":[],"ad":[]},"fC":{"b3":[],"ad":[]},"iD":{"b3":[],"ad":[]},"fD":{"b3":[],"ad":[]},"eF":{"b3":[],"ad":[]},"iE":{"b3":[],"ad":[]},"fE":{"b3":[],"ad":[]},"iF":{"b3":[],"ad":[]},"iG":{"b3":[],"ad":[]},"fF":{"b3":[],"ad":[]},"fG":{"b3":[],"ad":[]},"fH":{"b3":[],"ad":[]},"dV":{"b3":[],"ad":[]},"iH":{"b3":[],"ad":[]},"iI":{"b3":[],"ad":[]},"iJ":{"b3":[],"ad":[]},"aD":{"cg":[],"ad":[]},"iK":{"cg":[],"ad":[]},"iL":{"cg":[],"ad":[]},"cD":{"cg":[],"ad":[]},"iM":{"cg":[],"ad":[]},"fI":{"cg":[],"ad":[]},"iN":{"cg":[],"ad":[]},"eG":{"ch":[],"ad":[]},"iO":{"ch":[],"ad":[]},"iP":{"ch":[],"ad":[]},"iQ":{"ch":[],"ad":[]},"eH":{"ch":[],"ad":[]},"iR":{"ch":[],"ad":[]},"iS":{"ch":[],"ad":[]},"f1":{"D":["1","2"]},"a8":{"f1":["1","2"],"D":["1","2"]},"eC":{"i":["1"],"i.E":"1"},"dq":{"a1":["1"]},"b8":{"f1":["1","2"],"D":["1","2"]},"f2":{"cN":["1"],"aJ":["1"],"I":["1"],"i":["1"]},"ah":{"f2":["1"],"cN":["1"],"aJ":["1"],"I":["1"],"i":["1"]},"d3":{"f2":["1"],"cN":["1"],"aJ":["1"],"I":["1"],"i":["1"]},"jO":{"bC":[],"d2":[]},"dE":{"bC":[],"d2":[]},"hF":{"de":[],"aC":[]},"jS":{"aC":[]},"kJ":{"aC":[]},"iT":{"bz":[]},"bC":{"d2":[]},"jt":{"bC":[],"d2":[]},"ju":{"bC":[],"d2":[]},"kD":{"bC":[],"d2":[]},"ky":{"bC":[],"d2":[]},"eY":{"bC":[],"d2":[]},"ku":{"aC":[]},"bN":{"R":["1","2"],"k3":["1","2"],"D":["1","2"],"R.K":"1","R.V":"2"},"b2":{"I":["1"],"i":["1"],"i.E":"1"},"ej":{"a1":["1"]},"cs":{"I":["1"],"i":["1"],"i.E":"1"},"d9":{"a1":["1"]},"aG":{"I":["am<1,2>"],"i":["am<1,2>"],"i.E":"am<1,2>"},"d8":{"a1":["am<1,2>"]},"hn":{"bN":["1","2"],"R":["1","2"],"k3":["1","2"],"D":["1","2"],"R.K":"1","R.V":"2"},"ei":{"bN":["1","2"],"R":["1","2"],"k3":["1","2"],"D":["1","2"],"R.K":"1","R.V":"2"},"b3":{"ad":[]},"cg":{"ad":[]},"ch":{"ad":[]},"d5":{"p6":[],"kj":[]},"fB":{"hI":[],"bW":[]},"ln":{"i":["hI"],"i.E":"hI"},"b_":{"a1":["hI"]},"fn":{"bW":[]},"lJ":{"i":["bW"],"i.E":"bW"},"lK":{"a1":["bW"]},"fe":{"dI":[],"ar":[],"h5":[],"at":[]},"dI":{"ar":[],"h5":[],"at":[]},"hB":{"ar":[]},"lQ":{"h5":[]},"ka":{"xj":[],"ar":[],"at":[]},"bs":{"bU":["1"],"ar":[],"br":["1"]},"dJ":{"z":["u"],"bs":["u"],"h":["u"],"bU":["u"],"I":["u"],"ar":[],"br":["u"],"i":["u"],"aO":["u"]},"bX":{"z":["b"],"bs":["b"],"h":["b"],"bU":["b"],"I":["b"],"ar":[],"br":["b"],"i":["b"],"aO":["b"]},"hy":{"dJ":[],"ac":[],"z":["u"],"bs":["u"],"h":["u"],"bU":["u"],"I":["u"],"ar":[],"br":["u"],"i":["u"],"aO":["u"],"at":[],"z.E":"u","aO.E":"u"},"hz":{"dJ":[],"f4":[],"z":["u"],"bs":["u"],"h":["u"],"bU":["u"],"I":["u"],"ar":[],"br":["u"],"i":["u"],"aO":["u"],"at":[],"z.E":"u","aO.E":"u"},"kb":{"bX":[],"hi":[],"z":["b"],"bs":["b"],"h":["b"],"bU":["b"],"I":["b"],"ar":[],"br":["b"],"i":["b"],"aO":["b"],"at":[],"z.E":"b","aO.E":"b"},"hA":{"bX":[],"ef":[],"z":["b"],"bs":["b"],"h":["b"],"bU":["b"],"I":["b"],"ar":[],"br":["b"],"i":["b"],"aO":["b"],"at":[],"z.E":"b","aO.E":"b"},"kc":{"bX":[],"nH":[],"z":["b"],"bs":["b"],"h":["b"],"bU":["b"],"I":["b"],"ar":[],"br":["b"],"i":["b"],"aO":["b"],"at":[],"z.E":"b","aO.E":"b"},"hC":{"bX":[],"qn":[],"z":["b"],"bs":["b"],"h":["b"],"bU":["b"],"I":["b"],"ar":[],"br":["b"],"i":["b"],"aO":["b"],"at":[],"z.E":"b","aO.E":"b"},"hD":{"bX":[],"kH":[],"z":["b"],"bs":["b"],"h":["b"],"bU":["b"],"I":["b"],"ar":[],"br":["b"],"i":["b"],"aO":["b"],"at":[],"z.E":"b","aO.E":"b"},"hE":{"bX":[],"qo":[],"z":["b"],"bs":["b"],"h":["b"],"bU":["b"],"I":["b"],"ar":[],"br":["b"],"i":["b"],"aO":["b"],"at":[],"z.E":"b","aO.E":"b"},"dK":{"bX":[],"ax":[],"z":["b"],"bs":["b"],"h":["b"],"bU":["b"],"I":["b"],"ar":[],"br":["b"],"i":["b"],"aO":["b"],"at":[],"z.E":"b","aO.E":"b"},"lv":{"aC":[]},"fL":{"de":[],"aC":[]},"U":{"aw":["1"]},"k9":{"pC":["1"],"bd":["1"]},"W":{"a1":["1"]},"M":{"i":["1"],"i.E":"1"},"aZ":{"aC":[]},"cd":{"ie":["1"]},"et":{"an":["1"]},"eI":{"pC":["1"],"bd":["1"],"xY":["1"],"dn":["1"],"dm":["1"]},"cO":{"ia":["1"],"eI":["1"],"pC":["1"],"bd":["1"],"xY":["1"],"dn":["1"],"dm":["1"]},"dU":{"iU":["1"],"an":["1"],"an.T":"1"},"ez":{"bl":["1"],"es":["1"],"dn":["1"],"dm":["1"],"bl.T":"1"},"c3":{"lm":["1"]},"bl":{"es":["1"],"dn":["1"],"dm":["1"],"bl.T":"1"},"iU":{"an":["1"]},"dk":{"dl":["1"]},"fw":{"dl":["@"]},"lt":{"dl":["@"]},"fy":{"es":["1"]},"cj":{"EB":["1"]},"ij":{"an":["1"],"an.T":"1"},"ix":{"an":["1"],"an.T":"1"},"iy":{"cO":["1"],"ia":["1"],"eI":["1"],"k9":["1"],"pC":["1"],"bd":["1"],"xY":["1"],"dn":["1"],"dm":["1"]},"ik":{"an":["2"]},"fz":{"bl":["2"],"es":["2"],"dn":["2"],"dm":["2"],"bl.T":"2"},"iw":{"ik":["1","2"],"an":["2"],"an.T":"2"},"im":{"R":["1","2"],"D":["1","2"]},"ip":{"im":["1","2"],"R":["1","2"],"D":["1","2"],"R.K":"1","R.V":"2"},"eB":{"I":["1"],"i":["1"],"i.E":"1"},"io":{"a1":["1"]},"ir":{"bN":["1","2"],"R":["1","2"],"k3":["1","2"],"D":["1","2"],"R.K":"1","R.V":"2"},"cf":{"fJ":["1"],"cN":["1"],"xw":["1"],"aJ":["1"],"I":["1"],"i":["1"]},"is":{"cf":["1"],"fJ":["1"],"cN":["1"],"xw":["1"],"aJ":["1"],"I":["1"],"i":["1"]},"c1":{"a1":["1"]},"dO":{"z":["1"],"bP":["1"],"h":["1"],"I":["1"],"i":["1"],"z.E":"1","bP.E":"1"},"z":{"h":["1"],"I":["1"],"i":["1"]},"R":{"D":["1","2"]},"iu":{"I":["2"],"i":["2"],"i.E":"2"},"iv":{"a1":["2"]},"cN":{"aJ":["1"],"I":["1"],"i":["1"]},"fJ":{"cN":["1"],"aJ":["1"],"I":["1"],"i":["1"]},"lx":{"R":["c","@"],"D":["c","@"],"R.K":"c","R.V":"@"},"ly":{"S":["c"],"I":["c"],"i":["c"],"i.E":"c","S.E":"c"},"jg":{"ed":[],"cY":["c","h<b>"]},"lP":{"bj":["c","h<b>"]},"jh":{"bj":["c","h<b>"]},"lO":{"bj":["h<b>","c"]},"h3":{"bj":["h<b>","c"]},"jm":{"cY":["h<b>","c"]},"jo":{"bj":["h<b>","c"]},"jn":{"bj":["c","h<b>"]},"jr":{"bd":["h<b>"]},"ic":{"bd":["h<b>"]},"ed":{"cY":["c","h<b>"]},"hp":{"aC":[]},"jU":{"aC":[]},"jT":{"cY":["A?","c"]},"jW":{"bj":["A?","c"]},"jV":{"bj":["c","A?"]},"jY":{"ed":[],"cY":["c","h<b>"]},"k_":{"bj":["c","h<b>"]},"jZ":{"bj":["h<b>","c"]},"kN":{"ed":[],"cY":["c","h<b>"]},"kO":{"bj":["c","h<b>"]},"hZ":{"bj":["h<b>","c"]},"e9":{"bS":["e9"]},"u":{"b4":[],"bS":["b4"]},"ea":{"bS":["ea"]},"b":{"b4":[],"bS":["b4"]},"h":{"I":["1"],"i":["1"]},"b4":{"bS":["b4"]},"p6":{"kj":[]},"hI":{"bW":[]},"aJ":{"I":["1"],"i":["1"]},"c":{"bS":["c"],"kj":[]},"ji":{"aC":[]},"de":{"aC":[]},"co":{"aC":[]},"dM":{"aC":[]},"hh":{"dM":[],"aC":[]},"hY":{"aC":[]},"kI":{"aC":[]},"cy":{"aC":[]},"jv":{"aC":[]},"kf":{"aC":[]},"hT":{"aC":[]},"il":{"S":["1"],"I":["1"],"i":["1"],"i.E":"1","S.E":"1"},"lM":{"bz":[]},"aI":{"i":["b"],"i.E":"b"},"fi":{"a1":["b"]},"as":{"ED":[]},"iZ":{"dP":[]},"ci":{"dP":[]},"ls":{"dP":[]},"nH":{"h":["b"],"I":["b"],"i":["b"]},"ax":{"h":["b"],"I":["b"],"i":["b"]},"qo":{"h":["b"],"I":["b"],"i":["b"]},"hi":{"h":["b"],"I":["b"],"i":["b"]},"qn":{"h":["b"],"I":["b"],"i":["b"]},"ef":{"h":["b"],"I":["b"],"i":["b"]},"kH":{"h":["b"],"I":["b"],"i":["b"]},"ac":{"h":["u"],"I":["u"],"i":["u"]},"f4":{"h":["u"],"I":["u"],"i":["u"]},"jf":{"i":["aX"],"i.E":"aX"},"jq":{"cM":[]},"rf":{"cM":[]},"ld":{"hf":[]},"lf":{"K":[]},"lg":{"K":[]},"lh":{"K":[]},"li":{"K":[]},"lj":{"K":[]},"ll":{"K":[]},"hr":{"cM":[]},"cW":{"K":[]},"dy":{"K":[]},"h1":{"K":[]},"eW":{"K":[]},"h2":{"K":[]},"eX":{"K":[]},"pf":{"cM":[]},"jG":{"hf":[]},"bD":{"jN":[]},"db":{"cM":[]},"fx":{"i":["1"]},"h9":{"h":["1"],"fx":["1"],"I":["1"],"i":["1"]},"lC":{"xl":[]},"ih":{"pB":[]},"jA":{"bd":["d0"]},"jJ":{"bj":["h<b>","d0"]},"jK":{"bd":["h<b>"]},"lF":{"bj":["h<b>","d0"]},"lH":{"bd":["h<b>"]},"lG":{"bd":["h<b>"]},"kv":{"b1":[]},"k1":{"b1":[]},"k0":{"b1":[]},"kt":{"b1":[]},"jH":{"b1":[]},"jl":{"b1":[]},"kw":{"b1":[]},"fo":{"b1":[]},"kG":{"b1":[]},"kh":{"b1":[]},"kF":{"b1":[]},"aT":{"cL":[]},"fd":{"cL":[]},"c7":{"cL":[]},"kl":{"kE":[]},"lS":{"kE":[]},"fK":{"kE":[]},"jx":{"zT":[]},"jw":{"za":[]},"jp":{"xl":[]},"eZ":{"xl":[]},"f_":{"et":["h<b>"],"an":["h<b>"],"an.T":"h<b>","et.T":"h<b>"},"kr":{"h4":[]},"kB":{"fm":[]},"ki":{"K":[]},"P":{"cK":[]},"hJ":{"cK":[]},"ag":{"cK":[]},"F":{"p9":["1"],"v":["1"]},"dD":{"b5":["~","c"],"v":["c"],"b5.T":"~"},"hv":{"b5":["1","2"],"v":["2"],"b5.T":"1"},"hQ":{"cp":[]},"d_":{"cp":[]},"k7":{"cp":[]},"ke":{"cp":[]},"aS":{"cp":[]},"kp":{"cp":[]},"kP":{"cp":[]},"h8":{"ek":["1","1"],"v":["1"],"ek.R":"1"},"b5":{"v":["2"]},"hL":{"v":["+(1,2)"]},"hM":{"v":["+(1,2,3)"]},"hN":{"v":["+(1,2,3,4)"]},"hO":{"v":["+(1,2,3,4,5)"]},"hP":{"v":["+(1,2,3,4,5,6,7,8)"]},"ek":{"v":["2"]},"cv":{"b5":["1","1"],"v":["1"],"b5.T":"1"},"hS":{"b5":["1","1"],"v":["1"],"b5.T":"1"},"jC":{"v":["~"]},"dC":{"v":["1"]},"js":{"v":["c"]},"fk":{"v":["c"]},"jd":{"v":["c"]},"kC":{"v":["c"]},"hX":{"v":["c"]},"je":{"v":["c"]},"kq":{"v":["c"]},"bO":{"hs":["1"],"er":["1","h<1>"],"b5":["1","h<1>"],"v":["h<1>"],"b5.T":"1"},"hs":{"er":["1","h<1>"],"b5":["1","h<1>"],"v":["h<1>"]},"hH":{"er":["1","h<1>"],"b5":["1","h<1>"],"v":["h<1>"],"b5.T":"1"},"er":{"b5":["1","2"],"v":["2"]},"hG":{"a1":["1"]},"kV":{"dR":[]},"l6":{"K":[]},"l8":{"K":[]},"fr":{"i":["a_"],"i.E":"a_"},"kW":{"a1":["a_"]},"dh":{"aM":["a_"],"a_":[],"bh":[],"di":[],"aM.T":"a_"},"i2":{"aM":["a_"],"a_":[],"bh":[],"aM.T":"a_"},"kS":{"aM":["a_"],"a_":[],"bh":[],"aM.T":"a_"},"kT":{"aM":["a_"],"a_":[],"bh":[]},"kU":{"aM":["a_"],"fs":[],"a_":[],"bh":[],"aM.T":"a_"},"kX":{"aM":["a_"],"a_":[],"bh":[],"aM.T":"a_"},"kY":{"a_":[],"dS":["a_"],"bh":[],"dS.T":"a_"},"dQ":{"aM":["a_"],"fs":[],"a_":[],"dS":["a_"],"bh":[],"di":[],"dS.T":"a_","aM.T":"a_"},"a_":{"bh":[]},"l7":{"aM":["a_"],"a_":[],"bh":[],"aM.T":"a_"},"fu":{"aM":["a_"],"a_":[],"bh":[],"aM.T":"a_"},"fq":{"v":["c"]},"i3":{"bh":[]},"j0":{"i3":[],"bh":[]},"l4":{"v":["c"]},"i4":{"h9":["1"],"h":["1"],"fx":["1"],"I":["1"],"i":["1"]},"la":{"l9":[]},"kZ":{"bj":["h<ao>","c"]},"m8":{"ex":[],"bd":["h<ao>"]},"me":{"ex":[],"bd":["h<ao>"]},"cz":{"ao":[]},"cA":{"ao":[]},"cb":{"ao":[]},"cc":{"ao":[]},"c_":{"ao":[],"dj":[]},"cB":{"ao":[]},"bH":{"ao":[],"dj":[]},"i5":{"ao":[]},"ey":{"i5":[],"ao":[]},"l_":{"i":["ao"],"i.E":"ao"},"e8":{"bd":["1"]},"aV":{"dj":[]},"p9":{"v":["1"]}}'))
A.Fv(v.typeUniverse,JSON.parse('{"fp":1,"j1":2,"bs":1,"kA":2,"dl":1,"hJ":1}'))
var u={f:"\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\x00\u03f6\x00\u0404\u03f4 \u03f4\u03f6\u01f6\u01f6\u03f6\u03fc\u01f4\u03ff\u03ff\u0584\u03ff\u03ff\u03ff\u03ff\u03ff\u03ff\u03ff\u03ff\u03ff\u03ff\u05d4\u01f4\x00\u01f4\x00\u0504\u05c4\u03ff\u03ff\u03ff\u03ff\u03ff\u03ff\u03ff\u03ff\u03ff\u03ff\u03ff\u03ff\u03ff\u03ff\u03ff\u03ff\u03ff\u03ff\u03ff\u03ff\u03ff\u03ff\u03ff\u03ff\u03ff\u03ff\u0400\x00\u0400\u0200\u03f7\u0200\u03ff\u03ff\u03ff\u03ff\u03ff\u03ff\u03ff\u03ff\u03ff\u03ff\u03ff\u03ff\u03ff\u03ff\u03ff\u03ff\u03ff\u03ff\u03ff\u03ff\u03ff\u03ff\u03ff\u03ff\u03ff\u03ff\u0200\u0200\u0200\u03f7\x00",h:"A program assigned the dictionary forms. Expect one word in ten to be wrong.",c:"Error handler must accept one Object or one Object and a StackTrace as arguments, and return a value of the returned future's type",b:"ubsicap/ubs-open-license/main/dictionaries/"}
var t=(function rtii(){var s=A.ap
return{j4:s("@<~>"),eJ:s("aQ"),c:s("aX"),n:s("aZ"),l2:s("h5"),yp:s("xj"),EY:s("h6"),ji:s("bL"),hO:s("bS<@>"),w:s("a8<c,c>"),hq:s("a8<c,b>"),b:s("a8<c,c?>"),M:s("ah<c>"),vc:s("e8<h<a_>>"),DQ:s("e8<c>"),zG:s("e9"),E2:s("d0"),ya:s("ea"),he:s("I<@>"),DA:s("za"),jy:s("dC<c>"),cS:s("dC<~>"),yt:s("aC"),ju:s("P"),B:s("ac"),cE:s("f4"),d:s("K"),BO:s("d2"),gv:s("aw<ax>(dP)"),sr:s("b8<b,c>"),e:s("b8<b,h<b>>"),pa:s("d3<c0>"),pz:s("b9"),U:s("f6"),EE:s("hi"),fO:s("ef"),kT:s("nH"),Ad:s("i<ao>"),do:s("i<aV>"),qH:s("i<bh>"),oJ:s("i<u>"),tY:s("i<@>"),uI:s("i<b>"),AK:s("p<aQ>"),gE:s("p<aX>"),po:s("p<b1>"),cb:s("p<jB>"),Ch:s("p<cq>"),qs:s("p<ac>"),oI:s("p<f4>"),xa:s("p<aw<az>>"),rF:s("p<aw<A?>>"),ue:s("p<b9>"),pJ:s("p<ef>"),sy:s("p<i<bG>>"),sL:s("p<ar>"),tt:s("p<bk>"),iI:s("p<h<+(c,D<c,c>)>>"),jO:s("p<h<+(b,r)>>"),wU:s("p<h<+(ac,ac,b)>>"),tZ:s("p<h<c>>"),n7:s("p<h<eE>>"),dP:s("p<h<eK>>"),uw:s("p<h<b>>"),Fs:s("p<D<c,h<c>>>"),bk:s("p<D<c,A?>>"),aq:s("p<hx>"),s3:s("p<en>"),tl:s("p<A>"),y2:s("p<bu>"),Di:s("p<v<A>>"),Du:s("p<v<aS>>"),zL:s("p<v<+(c,aL)>>"),fb:s("p<v<c>>"),BB:s("p<v<bg>>"),i3:s("p<v<ao>>"),C:s("p<v<@>>"),y1:s("p<aS>"),Bm:s("p<fh>"),o3:s("p<+source,target(h<b>,h<b>)>"),k9:s("p<+(bE,c)>"),lx:s("p<+source,translation(bu,bu)>"),cI:s("p<+(p6,c)>"),d_:s("p<+(c,h<h<c>>)>"),vQ:s("p<+(c,D<c,c>)>"),Cp:s("p<+(c,aJ<b>)>"),J:s("p<+(c,c)>"),Bc:s("p<+pos,text(c,c)>"),lD:s("p<+(ax,ax)>"),bO:s("p<+(b,aJ<b>)>"),wt:s("p<+(b,c)>"),AI:s("p<+(b,r)>"),zm:s("p<+(b,u)>"),hC:s("p<+(b,b)>"),cr:s("p<+at,n(b,c)>"),ne:s("p<+from,to(b,b)>"),t0:s("p<+source,weight(b,u)>"),FE:s("p<+(ac,ac,b)>"),b9:s("p<+(h<h<eE>>,D<c,c>,b)>"),yL:s("p<+(v<@>,v<@>,v<@>)>"),Bn:s("p<+analysis,name,text(c,c,c)>"),s0:s("p<+(c,c,h<c>)>"),is:s("p<+name,shape,type(c,h<b>,b)>"),yF:s("p<+(u,b,b)>"),yf:s("p<+score,source,target(u,b,b)>"),nB:s("p<+(b,c,bE)>"),o:s("p<+end,layers,start(b,D<c,c>,b)>"),wF:s("p<+from,letters,to(b,b,b)>"),bD:s("p<+(c,h<b>,b,b)>"),zO:s("p<+a,b,c,d(b,b,b,b)>"),or:s("p<+(b,b,aJ<c>,D<c,c>)>"),b6:s("p<+from,name,shape,to,type(b,c,h<b>,b,b)>"),eY:s("p<+attended,down,forwarded,k,o,q,up,v(d7,bk,d7,bk,bk,bk,bk,bk)>"),s:s("p<c>"),B0:s("p<bF>"),k:s("p<ax>"),pW:s("p<dP>"),iz:s("p<bf>"),uC:s("p<bG>"),cc:s("p<dg>"),bd:s("p<dh>"),wS:s("p<ao>"),ha:s("p<a_>"),mJ:s("p<bH>"),vE:s("p<i7>"),lc:s("p<cP>"),Ca:s("p<lu>"),z2:s("p<fA>"),ye:s("p<eE>"),wv:s("p<eK>"),vs:s("p<lT>"),sj:s("p<r>"),zp:s("p<u>"),zz:s("p<@>"),t:s("p<b>"),ja:s("p<h<b>?>"),xC:s("p<D<c,u>?>"),Cf:s("p<A?>"),kK:s("p<aJ<b>?>"),yH:s("p<c?>"),os:s("p<ax?>"),r_:s("p<r?>"),fl:s("p<b4>"),sn:s("p<r(bf)>"),CP:s("br<@>"),Be:s("hk"),q:s("ar"),ud:s("d6"),Eh:s("bU<@>"),z6:s("fb"),vt:s("fc"),ra:s("d7"),lZ:s("bO<A>"),v3:s("bO<c>"),vy:s("bO<@>"),hB:s("ba"),pg:s("bk"),oT:s("h<ef>"),nC:s("h<bk>"),EC:s("h<D<c,h<c>>>"),Em:s("h<hx>"),lC:s("h<A>"),nh:s("h<aS>"),uG:s("h<+source,target(h<b>,h<b>)>"),Ar:s("h<+from,to(b,b)>"),BF:s("h<+(ac,ac,b)>"),zD:s("h<+(ac,ac,b)>(b)"),AF:s("h<+name,shape,type(c,h<b>,b)>"),kR:s("h<+(b,b,aJ<c>,D<c,c>)>"),a:s("h<c>"),d5:s("h<ax>"),u:s("h<bf>"),lE:s("h<dg>"),sV:s("h<ao>"),o0:s("h<aV>"),z0:s("h<eK>"),DP:s("h<r>"),dd:s("h<u>"),j:s("h<@>"),L:s("h<b>"),W:s("h<A?>"),iP:s("h<c?>"),CV:s("h<r?>"),hy:s("cL"),km:s("am<c,u>"),yx:s("am<c,h<c>>"),yz:s("D<c,c>"),gG:s("D<c,u>"),Fu:s("D<c,b>"),G:s("D<@,@>"),Fj:s("D<b,u>"),tv:s("D<b9,c?>"),yO:s("D<+(b,c),b>"),yZ:s("D<c,D<c,u>>"),qT:s("D<c,+(b,D<c,c>)>"),f:s("D<c,A?>"),mE:s("D<A?,A?>"),zK:s("ai<c,c>"),nf:s("ai<c,@>"),lQ:s("bW"),rn:s("em"),Br:s("en"),m5:s("k9<h<b>>"),rV:s("fe"),Eg:s("dJ"),eK:s("bX"),iT:s("dK"),P:s("az"),K:s("A"),cd:s("cv<+(c,aL)>"),kf:s("cv<c>"),ww:s("cv<c?>"),uA:s("cv<bg?>"),so:s("db"),AW:s("bu"),D_:s("hG<ao>"),Ah:s("v<@>"),kB:s("aS"),qq:s("dM"),op:s("K7"),ep:s("+()"),aF:s("+(ac,b)(b)"),vH:s("+links,text(h<+source,weight(b,u)>,c)"),bA:s("+source,target(h<b>,h<b>)"),ke:s("+(c,h<c>)"),es:s("+(c,aJ<b>)"),R:s("+(c,aL)"),n6:s("+bytes,warnings(ax,D<c,b>)"),rf:s("+(u,u)"),sT:s("+(u,D<c,h<c>>?)"),fD:s("+(b,D<c,c>)"),vX:s("+(b,aJ<b>)"),jr:s("+(b,c)"),dM:s("+(b,r)"),m:s("+(b,b)"),zS:s("+from,to(b,b)"),wD:s("+(A?,A?)"),mb:s("+(ac,ac,b)"),sl:s("+(h<h<eE>>,D<c,c>,b)"),aA:s("+(c,c,h<c>)"),dT:s("+(u,b,b)"),iq:s("+score,source,target(u,b,b)"),EW:s("+(b,c,bE)"),r7:s("+end,layers,start(b,D<c,c>,b)"),ls:s("+from,letters,to(b,b,b)"),zZ:s("+a,b,c,d(b,b,b,b)"),dI:s("+(b,b,aJ<c>,D<c,c>)"),r3:s("+from,name,shape,to,type(b,c,h<b>,b,b)"),g4:s("F<h<aV>>"),Q:s("F<+(c,aL)>"),h:s("F<c>"),ft:s("F<cz>"),lf:s("F<cA>"),yn:s("F<cb>"),xy:s("F<cc>"),e5:s("F<bg>"),BY:s("F<c_>"),oq:s("F<ao>"),k_:s("F<aV>"),ih:s("F<cB>"),xg:s("F<bH>"),dE:s("F<i5>"),iF:s("F<@>"),go:s("F<~>"),F:s("hI"),zk:s("p9<@>"),ey:s("ks"),tk:s("bY<+a,b,c,d(b,b,b,b)>"),q6:s("bY<c>"),V:s("aI"),j5:s("hL<c,c>"),sW:s("hP<c,c,c,bg?,c,c?,c,c>"),CO:s("aJ<c0>"),oG:s("aJ<b>"),qM:s("bd<d0>"),ro:s("bd<c>"),l:s("bz"),gC:s("pB"),xX:s("an<h<b>>"),c1:s("an<@>"),Cj:s("fm"),N:s("c"),I:s("c(bW)"),ff:s("c(c)"),dm:s("eu<+(u,b,b)>"),y:s("ag<c>"),kX:s("ag<~>"),DY:s("bF"),fL:s("zT"),sg:s("at"),bs:s("de"),ys:s("qn"),Dd:s("kH"),gJ:s("qo"),p:s("ax"),qF:s("dN"),np:s("dO<aX>"),eP:s("dP"),BP:s("a6<+end,layers,start(b,D<c,c>,b)>"),vY:s("a6<c>"),uc:s("a6<b>"),q9:s("i0<dQ>"),T:s("bf"),xP:s("bG"),e0:s("dg"),kx:s("dh"),s5:s("cz"),vq:s("cA"),ow:s("cb"),E4:s("fr"),i7:s("cc"),v6:s("bg"),lX:s("c_"),hS:s("dR"),D3:s("ao"),bN:s("aV"),hF:s("di"),Dw:s("dj"),c5:s("bh"),D:s("a_"),lw:s("cB"),j3:s("bH"),oO:s("i5"),qn:s("cd<ax>"),le:s("cd<A?>"),hb:s("cd<~>"),oy:s("cP"),Dy:s("U<ax>"),r:s("U<r>"),_:s("U<@>"),AJ:s("U<b>"),nR:s("U<A?>"),rK:s("U<~>"),BT:s("ip<A?,A?>"),f8:s("fA"),bY:s("is<v<@>>"),ua:s("ix<h<b>>"),hX:s("lE"),t1:s("c3<A?>"),yQ:s("cj<h<b>>"),i4:s("cj<+links,text(h<+source,weight(b,u)>,c)>"),dG:s("M<aS>"),dp:s("M<+form,lemma(c,c)>"),v9:s("M<+(u,D<c,h<c>>?)>"),pq:s("M<+(b,A)>"),of:s("M<c>"),C4:s("M<i7>"),gq:s("M<lD>"),g:s("M<u>"),CC:s("M<b>"),y7:s("M<ac?>"),u_:s("M<i<bG>?>"),ui:s("M<h<h<c>>?>"),A4:s("M<h<bF>?>"),hv:s("M<h<bG>?>"),l4:s("M<+links,text(h<+source,weight(b,u)>,c)?>"),kI:s("M<fl?>"),Y:s("M<~>"),a7:s("eK"),v:s("r"),bl:s("r(A)"),E7:s("r(+end,layers,start(b,D<c,c>,b))"),Ag:s("r(c)"),C3:s("r(bf)"),CN:s("r(b)"),i:s("u"),z:s("@"),pF:s("@()"),h_:s("@(A)"),nW:s("@(A,bz)"),cz:s("@(c)"),S:s("b"),xS:s("aX?"),eZ:s("aw<az>?"),uh:s("ar?"),hE:s("h<ac>?"),jS:s("h<@>?"),pC:s("h<A?>?"),iG:s("h<r?>?"),ym:s("D<A?,A?>?"),id:s("dK?"),qo:s("da?"),X:s("A?"),xF:s("fl?"),hR:s("bz?"),x:s("c?"),A:s("c(bW)?"),Fx:s("ax?"),nT:s("ax?(c)"),ak:s("bg?"),Ed:s("dl<@>?"),f7:s("dp<@,@>?"),Af:s("lA?"),k7:s("r?"),u6:s("u?"),lo:s("b?"),hZ:s("b(b)?"),s7:s("b4?"),Z:s("~()?"),E:s("b4"),H:s("~"),O:s("~()"),mA:s("~(ac)"),en:s("~(i<a_>)"),iC:s("~(ar)"),eU:s("~(h<b>)"),eC:s("~(A)"),sp:s("~(A,bz)"),ma:s("~(c)"),iJ:s("~(c,@)"),mq:s("~(u)"),mX:s("~(b)"),xZ:s("~(b,@)"),bP:s("~(b,b,ac,b)"),mP:s("~(A?)")}})();(function constants(){var s=hunkHelpers.makeConstList
B.cJ=J.jP.prototype
B.a=J.p.prototype
B.cK=J.hj.prototype
B.c=J.f7.prototype
B.m=J.f8.prototype
B.b=J.dF.prototype
B.cL=J.d6.prototype
B.cM=J.hm.prototype
B.h=A.hy.prototype
B.H=A.hz.prototype
B.C=A.hA.prototype
B.p=A.hC.prototype
B.n=A.hD.prototype
B.d=A.dK.prototype
B.bh=J.kk.prototype
B.aj=J.dN.prototype
B.bz=new A.h_(0,"relu")
B.bA=new A.h_(1,"silu")
B.bB=new A.h_(2,"gelu")
B.bN=new A.h3(!1,127)
B.bO=new A.h3(!0,127)
B.a2=new A.jh(127)
B.f=new A.h6(0,"littleEndian")
B.M=new A.h6(1,"bigEndian")
B.c0=new A.ij(A.ap("ij<h<b>>"))
B.bP=new A.f_(B.c0)
B.bQ=new A.dE(A.BB(),A.ap("dE<u>"))
B.a3=new A.dE(A.BB(),A.ap("dE<b>"))
B.bR=new A.jg()
B.iq=new A.jo()
B.bS=new A.jm()
B.bT=new A.jn()
B.ir=new A.jz(A.ap("jz<0&>"))
B.a4=new A.ea()
B.ap=new A.hc(A.ap("hc<0&>"))
B.a5=new A.jD()
B.P=new A.jD()
B.aq=function getTagFallback(o) {
  var s = Object.prototype.toString.call(o);
  return s.substring(8, s.length - 1);
}
B.bU=function() {
  var toStringFunction = Object.prototype.toString;
  function getTag(o) {
    var s = toStringFunction.call(o);
    return s.substring(8, s.length - 1);
  }
  function getUnknownTag(object, tag) {
    if (/^HTML[A-Z].*Element$/.test(tag)) {
      var name = toStringFunction.call(object);
      if (name == "[object Object]") return null;
      return "HTMLElement";
    }
  }
  function getUnknownTagGenericBrowser(object, tag) {
    if (object instanceof HTMLElement) return "HTMLElement";
    return getUnknownTag(object, tag);
  }
  function prototypeForTag(tag) {
    if (typeof window == "undefined") return null;
    if (typeof window[tag] == "undefined") return null;
    var constructor = window[tag];
    if (typeof constructor != "function") return null;
    return constructor.prototype;
  }
  function discriminator(tag) { return null; }
  var isBrowser = typeof HTMLElement == "function";
  return {
    getTag: getTag,
    getUnknownTag: isBrowser ? getUnknownTagGenericBrowser : getUnknownTag,
    prototypeForTag: prototypeForTag,
    discriminator: discriminator };
}
B.bZ=function(getTagFallback) {
  return function(hooks) {
    if (typeof navigator != "object") return hooks;
    var userAgent = navigator.userAgent;
    if (typeof userAgent != "string") return hooks;
    if (userAgent.indexOf("DumpRenderTree") >= 0) return hooks;
    if (userAgent.indexOf("Chrome") >= 0) {
      function confirm(p) {
        return typeof window == "object" && window[p] && window[p].name == p;
      }
      if (confirm("Window") && confirm("HTMLElement")) return hooks;
    }
    hooks.getTag = getTagFallback;
  };
}
B.bV=function(hooks) {
  if (typeof dartExperimentalFixupGetTag != "function") return hooks;
  hooks.getTag = dartExperimentalFixupGetTag(hooks.getTag);
}
B.bY=function(hooks) {
  if (typeof navigator != "object") return hooks;
  var userAgent = navigator.userAgent;
  if (typeof userAgent != "string") return hooks;
  if (userAgent.indexOf("Firefox") == -1) return hooks;
  var getTag = hooks.getTag;
  var quickMap = {
    "BeforeUnloadEvent": "Event",
    "DataTransfer": "Clipboard",
    "GeoGeolocation": "Geolocation",
    "Location": "!Location",
    "WorkerMessageEvent": "MessageEvent",
    "XMLDocument": "!Document"};
  function getTagFirefox(o) {
    var tag = getTag(o);
    return quickMap[tag] || tag;
  }
  hooks.getTag = getTagFirefox;
}
B.bX=function(hooks) {
  if (typeof navigator != "object") return hooks;
  var userAgent = navigator.userAgent;
  if (typeof userAgent != "string") return hooks;
  if (userAgent.indexOf("Trident/") == -1) return hooks;
  var getTag = hooks.getTag;
  var quickMap = {
    "BeforeUnloadEvent": "Event",
    "DataTransfer": "Clipboard",
    "HTMLDDElement": "HTMLElement",
    "HTMLDTElement": "HTMLElement",
    "HTMLPhraseElement": "HTMLElement",
    "Position": "Geoposition"
  };
  function getTagIE(o) {
    var tag = getTag(o);
    var newTag = quickMap[tag];
    if (newTag) return newTag;
    if (tag == "Object") {
      if (window.DataView && (o instanceof window.DataView)) return "DataView";
    }
    return tag;
  }
  function prototypeForTagIE(tag) {
    var constructor = window[tag];
    if (constructor == null) return null;
    return constructor.prototype;
  }
  hooks.getTag = getTagIE;
  hooks.prototypeForTag = prototypeForTagIE;
}
B.bW=function(hooks) {
  var getTag = hooks.getTag;
  var prototypeForTag = hooks.prototypeForTag;
  function getTagFixed(o) {
    var tag = getTag(o);
    if (tag == "Document") {
      if (!!o.xmlVersion) return "!Document";
      return "!HTMLDocument";
    }
    return tag;
  }
  function prototypeForTagFixed(tag) {
    if (tag == "Document") return null;
    return prototypeForTag(tag);
  }
  hooks.getTag = getTagFixed;
  hooks.prototypeForTag = prototypeForTagFixed;
}
B.ar=function(hooks) { return hooks; }

B.k=new A.jT()
B.a6=new A.jY()
B.Q=new A.ob()
B.R=new A.k6(A.ap("k6<aV>"))
B.c_=new A.kf()
B.i=new A.pc()
B.j=new A.kN()
B.l=new A.kO()
B.as=new A.kP()
B.fc={amp:0,apos:1,gt:2,lt:3,quot:4}
B.ep=new A.a8(B.fc,["&","'",">","<",'"'],t.w)
B.a7=new A.kV()
B.v=new A.rp()
B.a8=new A.lt()
B.c1=new A.th()
B.at=new A.lF()
B.c2=new A.lI()
B.N=new A.lM()
B.S=new A.cZ(0,"none")
B.au=new A.cZ(1,"deflate")
B.av=new A.cZ(2,"bzip2")
B.a9=new A.cZ(3,"zstd")
B.aw=new A.cZ(4,"lzma")
B.ax=new A.cZ(5,"xz")
B.c3=new A.d_(!1)
B.y=new A.d_(!0)
B.c4=new A.cq(0,"orth")
B.c5=new A.cq(1,"lower")
B.c6=new A.cq(2,"norm")
B.c7=new A.cq(3,"prefix")
B.c8=new A.cq(4,"suffix")
B.c9=new A.cq(5,"shape")
B.ca=new A.cq(6,"spacy")
B.cb=new A.cq(7,"isSpace")
B.ay=new A.K("This model cuts text in a way that is not supported",null,null)
B.cc=new A.K('This model is not of the kind "bert"',null,null)
B.cd=new A.K('This model is not of the kind "marian"',null,null)
B.ce=new A.K("Invalid Huffman code length",null,null)
B.cf=new A.K("Only unigram models are supported",null,null)
B.cg=new A.K("Damaged SentencePiece model",null,null)
B.ch=new A.K("Not a CrispFolio pack",null,null)
B.ci=new A.K("Models with two vocabularies are not supported",null,null)
B.cj=new A.K("This variant of Marian is not supported",null,null)
B.ck=new A.K("The vectors of the pipeline cannot be read",null,null)
B.cl=new A.K("The vectors that this pipeline shares are missing",null,null)
B.az=new A.K("Empty table",null,null)
B.cm=new A.K("Not a BERT model of the usual kind",null,null)
B.cn=new A.K("Not a Marian model",null,null)
B.co=new A.K("The rules for lemmas cannot be read",null,null)
B.cp=new A.K("This is not a package of a spaCy pipeline",null,null)
B.cq=new A.K("The vectors of the words are missing",null,null)
B.cr=new A.K("This is not a GGUF model file",null,null)
B.aA=new A.K("Truncated pack",null,null)
B.cs=new A.K("The transformer reads a text in an unknown way",null,null)
B.ct=new A.K("A morphologizer that extends forms is not supported",null,null)
B.cu=new A.K("Incomplete Huffman table",null,null)
B.cv=new A.K("Unexpected JSON in the pipeline",null,null)
B.cw=new A.K("Only models with WordPiece are supported",null,null)
B.cx=new A.K("Models that tell accents apart are not supported",null,null)
B.cy=new A.K("This model does not analyse words",null,null)
B.cz=new A.K("The file is not a thinc model",null,null)
B.cA=new A.K("Not a MACULA table",null,null)
B.aa=new A.K("A tagger of the pipeline does not fit its labels",null,null)
B.cB=new A.K("The model is incomplete",null,null)
B.cC=new A.K("Pipelines with a table of word vectors are not supported",null,null)
B.cD=new A.K("The parser of the pipeline is of an unknown kind",null,null)
B.cE=new A.K("The model file is incomplete",null,null)
B.cF=new A.K("Oversubscribed Huffman table",null,null)
B.cG=new A.K("This package has to be converted first: see tool/grecy_transformer.py",null,null)
B.cH=new A.K("No OpenITI magic value in the first line",null,null)
B.aB=new A.K("The encoder of the pipeline is of an unknown kind",null,null)
B.cI=new A.K("Unexpected key in a table of the pipeline",null,null)
B.aC=new A.b9(0,0)
B.cN=new A.jV(null)
B.cO=new A.jW(null)
B.cP=new A.jZ(!1,255)
B.cQ=new A.k_(255)
B.d1=s(["Semantic domains come with the UBS Dictionary of Biblical Hebrew.","Articles that exist only as the vowel of a preposition are left out."],t.s)
B.d2=s([0,0],t.t)
B.d3=s([0,1,2,4],t.t)
B.T=s([0,512,768],t.t)
B.d9=s([1280,1344,1376],t.t)
B.dh=s([1,4,8],t.t)
B.aE=s([35,31,52],t.t)
B.aF=s([4294967295,16777215,65535,255],t.t)
B.di=s(["The text may be passed on only unchanged and with a link to tanzil.net."],t.s)
B.dj=s([0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,1,1,1,1,2,2,3,3,4,4,5,7,8,9,10,11,12,13,14,15,16],t.t)
B.dk=s([66,90,104],t.t)
B.aQ=s([0,1,2,2,3,3,3,3],t.t)
B.dl=s([6,5,6],t.t)
B.dp=s(["May be passed on only unchanged and with credit to QuranEnc.com."],t.s)
B.ds=s([9,8,9],t.t)
B.bC=new A.h0(0,"lemmas")
B.bD=new A.h0(1,"meanings")
B.dv=s([B.bC,B.bD],A.ap("p<h0>"))
B.J=s([768,788,230,789,789,232,790,793,220,794,794,232,795,795,216,796,800,220,801,802,202,803,806,220,807,808,202,809,819,220,820,824,1,825,828,220,829,836,230,837,837,240,838,838,230,839,841,220,842,844,230,845,846,220,847,847,255,848,850,230,851,854,220,855,855,230,856,856,232,857,858,220,859,859,230,860,860,233,861,862,234,863,863,233,864,865,234,866,866,233,867,879,230,1155,1159,230,1160,1161,255,1425,1425,220,1426,1429,230,1430,1430,220,1431,1433,230,1434,1434,222,1435,1435,220,1436,1441,230,1442,1447,220,1448,1449,230,1450,1450,220,1451,1452,230,1453,1453,222,1454,1454,228,1455,1455,230,1456,1456,10,1457,1457,11,1458,1458,12,1459,1459,13,1460,1460,14,1461,1461,15,1462,1462,16,1463,1463,17,1464,1464,18,1465,1466,19,1467,1467,20,1468,1468,21,1469,1469,22,1471,1471,23,1473,1473,24,1474,1474,25,1476,1476,230,1477,1477,220,1479,1479,18,1552,1559,230,1560,1560,30,1561,1561,31,1562,1562,32,1611,1611,27,1612,1612,28,1613,1613,29,1614,1614,30,1615,1615,31,1616,1616,32,1617,1617,33,1618,1618,34,1619,1620,230,1621,1622,220,1623,1627,230,1628,1628,220,1629,1630,230,1631,1631,220,1648,1648,35,1750,1756,230,1759,1762,230,1763,1763,220,1764,1764,230,1767,1768,230,1770,1770,220,1771,1772,230,1773,1773,220,1809,1809,36,1840,1840,230,1841,1841,220,1842,1843,230,1844,1844,220,1845,1846,230,1847,1849,220,1850,1850,230,1851,1852,220,1853,1853,230,1854,1854,220,1855,1857,230,1858,1858,220,1859,1859,230,1860,1860,220,1861,1861,230,1862,1862,220,1863,1863,230,1864,1864,220,1865,1866,230,1958,1968,255,2027,2033,230,2034,2034,220,2035,2035,230,2045,2045,220,2070,2073,230,2075,2083,230,2085,2087,230,2089,2093,230,2137,2139,220,2200,2200,230,2201,2203,220,2204,2207,230,2250,2254,230,2255,2259,220,2260,2273,230,2275,2275,220,2276,2277,230,2278,2278,220,2279,2280,230,2281,2281,220,2282,2284,230,2285,2287,220,2288,2288,27,2289,2289,28,2290,2290,29,2291,2293,230,2294,2294,220,2295,2296,230,2297,2298,220,2299,2303,230,2304,2306,255,2362,2362,255,2364,2364,7,2369,2376,255,2381,2381,9,2385,2385,230,2386,2386,220,2387,2388,230,2389,2391,255,2402,2403,255,2433,2433,255,2492,2492,7,2497,2500,255,2509,2509,9,2530,2531,255,2558,2558,230,2561,2562,255,2620,2620,7,2625,2626,255,2631,2632,255,2635,2636,255,2637,2637,9,2641,2641,255,2672,2673,255,2677,2677,255,2689,2690,255,2748,2748,7,2753,2757,255,2759,2760,255,2765,2765,9,2786,2787,255,2810,2815,255,2817,2817,255,2876,2876,7,2879,2879,255,2881,2884,255,2893,2893,9,2901,2902,255,2914,2915,255,2946,2946,255,3008,3008,255,3021,3021,9,3072,3072,255,3076,3076,255,3132,3132,7,3134,3136,255,3142,3144,255,3146,3148,255,3149,3149,9,3157,3157,84,3158,3158,91,3170,3171,255,3201,3201,255,3260,3260,7,3263,3263,255,3270,3270,255,3276,3276,255,3277,3277,9,3298,3299,255,3328,3329,255,3387,3388,9,3393,3396,255,3405,3405,9,3426,3427,255,3457,3457,255,3530,3530,9,3538,3540,255,3542,3542,255,3633,3633,255,3636,3639,255,3640,3641,103,3642,3642,9,3655,3655,255,3656,3659,107,3660,3662,255,3761,3761,255,3764,3767,255,3768,3769,118,3770,3770,9,3771,3772,255,3784,3787,122,3788,3790,255,3864,3865,220,3893,3893,220,3895,3895,220,3897,3897,216,3953,3953,129,3954,3954,130,3955,3955,255,3956,3956,132,3957,3961,255,3962,3965,130,3966,3966,255,3968,3968,130,3969,3969,255,3970,3971,230,3972,3972,9,3974,3975,230,3981,3991,255,3993,4028,255,4038,4038,220,4141,4144,255,4146,4150,255,4151,4151,7,4153,4154,9,4157,4158,255,4184,4185,255,4190,4192,255,4209,4212,255,4226,4226,255,4229,4230,255,4237,4237,220,4253,4253,255,4957,4959,230,5906,5907,255,5908,5909,9,5938,5939,255,5940,5940,9,5970,5971,255,6002,6003,255,6068,6069,255,6071,6077,255,6086,6086,255,6089,6097,255,6098,6098,9,6099,6099,255,6109,6109,230,6155,6157,255,6159,6159,255,6277,6278,255,6313,6313,228,6432,6434,255,6439,6440,255,6450,6450,255,6457,6457,222,6458,6458,230,6459,6459,220,6679,6679,230,6680,6680,220,6683,6683,255,6742,6742,255,6744,6750,255,6752,6752,9,6754,6754,255,6757,6764,255,6771,6772,255,6773,6780,230,6783,6783,220,6832,6836,230,6837,6842,220,6843,6844,230,6845,6845,220,6846,6846,255,6847,6848,220,6849,6850,230,6851,6852,220,6853,6857,230,6858,6858,220,6859,6862,230,6912,6915,255,6964,6964,7,6966,6970,255,6972,6972,255,6978,6978,255,6980,6980,9,7019,7019,230,7020,7020,220,7021,7027,230,7040,7041,255,7074,7077,255,7080,7081,255,7082,7083,9,7084,7085,255,7142,7142,7,7144,7145,255,7149,7149,255,7151,7153,255,7154,7155,9,7212,7219,255,7222,7222,255,7223,7223,7,7376,7378,230,7380,7380,1,7381,7385,220,7386,7387,230,7388,7391,220,7392,7392,230,7394,7400,1,7405,7405,220,7412,7412,230,7416,7417,230,7616,7617,230,7618,7618,220,7619,7625,230,7626,7626,220,7627,7628,230,7629,7629,234,7630,7630,214,7631,7631,220,7632,7632,202,7633,7669,230,7670,7670,232,7671,7672,228,7673,7673,220,7674,7674,218,7675,7675,230,7676,7676,233,7677,7677,220,7678,7678,230,7679,7679,220,8400,8401,230,8402,8403,1,8404,8407,230,8408,8410,1,8411,8412,230,8413,8416,255,8417,8417,230,8418,8420,255,8421,8422,1,8423,8423,230,8424,8424,220,8425,8425,230,8426,8427,1,8428,8431,220,8432,8432,230,11503,11505,230,11647,11647,9,11744,11775,230,12330,12330,218,12331,12331,228,12332,12332,232,12333,12333,222,12334,12335,224,12441,12442,8,42607,42607,230,42608,42610,255,42612,42621,230,42654,42655,230,42736,42737,230,43010,43010,255,43014,43014,9,43019,43019,255,43045,43046,255,43052,43052,9,43204,43204,9,43205,43205,255,43232,43249,230,43263,43263,255,43302,43306,255,43307,43309,220,43335,43345,255,43347,43347,9,43392,43394,255,43443,43443,7,43446,43449,255,43452,43453,255,43456,43456,9,43493,43493,255,43561,43566,255,43569,43570,255,43573,43574,255,43587,43587,255,43596,43596,255,43644,43644,255,43696,43696,230,43698,43699,230,43700,43700,220,43703,43704,230,43710,43711,230,43713,43713,230,43756,43757,255,43766,43766,9,44005,44005,255,44008,44008,255,44013,44013,9,64286,64286,26,65024,65039,255,65056,65062,230,65063,65069,220,65070,65071,230,66045,66045,220,66272,66272,220,66422,66426,230,68097,68099,255,68101,68102,255,68108,68108,255,68109,68109,220,68110,68110,255,68111,68111,230,68152,68152,230,68153,68153,1,68154,68154,220,68159,68159,9,68325,68325,230,68326,68326,220,68900,68903,230,69291,69292,230,69373,69375,220,69446,69447,220,69448,69450,230,69451,69451,220,69452,69452,230,69453,69456,220,69506,69506,230,69507,69507,220,69508,69508,230,69509,69509,220,69633,69633,255,69688,69701,255,69702,69702,9,69744,69744,9,69747,69748,255,69759,69759,9,69760,69761,255,69811,69814,255,69817,69817,9,69818,69818,7,69826,69826,255,69888,69890,230,69927,69931,255,69933,69938,255,69939,69940,9,70003,70003,7,70016,70017,255,70070,70078,255,70080,70080,9,70089,70089,255,70090,70090,7,70091,70092,255,70095,70095,255,70191,70193,255,70196,70196,255,70197,70197,9,70198,70198,7,70199,70199,255,70206,70206,255,70209,70209,255,70367,70367,255,70371,70376,255,70377,70377,7,70378,70378,9,70400,70401,255,70459,70460,7,70464,70464,255,70477,70477,9,70502,70508,230,70512,70516,230,70712,70719,255,70722,70722,9,70723,70724,255,70726,70726,7,70750,70750,230,70835,70840,255,70842,70842,255,70847,70848,255,70850,70850,9,70851,70851,7,71090,71093,255,71100,71101,255,71103,71103,9,71104,71104,7,71132,71133,255,71219,71226,255,71229,71229,255,71231,71231,9,71232,71232,255,71339,71339,255,71341,71341,255,71344,71349,255,71350,71350,9,71351,71351,7,71453,71455,255,71458,71461,255,71463,71466,255,71467,71467,9,71727,71735,255,71737,71737,9,71738,71738,7,71995,71996,255,71997,71998,9,72003,72003,7,72148,72151,255,72154,72155,255,72160,72160,9,72193,72202,255,72243,72243,255,72244,72244,9,72245,72248,255,72251,72254,255,72263,72263,9,72273,72278,255,72281,72283,255,72330,72342,255,72344,72344,255,72345,72345,9,72752,72758,255,72760,72765,255,72767,72767,9,72850,72871,255,72874,72880,255,72882,72883,255,72885,72886,255,73009,73014,255,73018,73018,255,73020,73021,255,73023,73025,255,73026,73026,7,73027,73027,255,73028,73029,9,73031,73031,255,73104,73105,255,73109,73109,255,73111,73111,9,73459,73460,255,73472,73473,255,73526,73530,255,73536,73536,255,73537,73538,9,78912,78912,255,78919,78933,255,92912,92916,1,92976,92982,230,94031,94031,255,94095,94098,255,94180,94180,255,94192,94193,6,113821,113821,255,113822,113822,1,118528,118573,255,118576,118598,255,119141,119142,216,119143,119145,1,119149,119149,226,119150,119154,216,119163,119170,220,119173,119177,230,119178,119179,220,119210,119213,230,119362,119364,230,121344,121398,255,121403,121452,255,121461,121461,255,121476,121476,255,121499,121503,255,121505,121519,255,122880,122886,230,122888,122904,230,122907,122913,230,122915,122916,230,122918,122922,230,123023,123023,230,123184,123190,230,123566,123566,230,123628,123631,230,124140,124141,232,124142,124142,220,124143,124143,230,125136,125142,220,125252,125257,230,125258,125258,7,917760,917999,255],t.t)
B.is=new A.ha(0,"bundle")
B.d0=new A.ba("CC0-1.0")
B.d_=new A.ba("LicenseRef-Public-Domain")
B.it=new A.ha(1,"download")
B.cS=new A.ba("CC-BY-3.0")
B.cR=new A.ba("CC-BY-4.0")
B.cW=new A.ba("CC-BY-SA-3.0")
B.cX=new A.ba("CC-BY-SA-4.0")
B.cT=new A.ba("CC-BY-NC-4.0")
B.cU=new A.ba("CC-BY-NC-SA-3.0")
B.cV=new A.ba("CC-BY-NC-SA-4.0")
B.cZ=new A.ba("LicenseRef-QuranEnc")
B.iu=new A.ha(2,"live")
B.cY=new A.ba("LicenseRef-Unknown")
B.aS=s([B.d0,B.d_,B.cS,B.cR,B.cW,B.cX,B.cT,B.cU,B.cV,B.cZ,B.cY],A.ap("p<ba>"))
B.dx=s(["Words added for clarity can be found with `supplied:yes`.","The translation follows its own choice of Greek readings, so a few words have no counterpart in other editions."],t.s)
B.dy=s([0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,18,20,22,24,28,32,40,48,64,128,256,512,1024,2048,4096,8192,16384,32768,65536],t.t)
B.fU=new A.m("\u03c4\u03c4","\u03c3")
B.X=new A.m("(\\p{L})\\1+","")
B.fD=new A.m("\u03b5\u03b9|\u03bf\u03b9|\u03c5\u03b9|\u03b7|\u03c5","\u03b9")
B.h2=new A.m("\u03b1\u03b9","\u03b5")
B.fL=new A.m("\u03c9","\u03bf")
B.fJ=new A.m("\u03b9{2,}","\u03b9")
B.dA=s([B.fU,B.X,B.fD,B.h2,B.fL,B.fJ],t.J)
B.D=s([2781242211,2230877308,2582542199,2381740923,234877682,3184946027,2984144751,1418839493,1348481072,50462977,2848876391,2102799147,434634494,1656084439,3863849899,2599188086,1167051466,2636087938,1082771913,2281340285,368048890,3954334041,3381544775,201060592,3963727277,1739838676,4250903202,3930435503,3206782108,4149453988,2531553906,1536934080,3262494647,484572669,2923271059,1783375398,1517041206,1098792767,49674231,1334037708,1550332980,4098991525,886171109,150598129,2481090929,1940642008,1398944049,1059722517,201851908,1385547719,1699095331,1587397571,674240536,2704774806,252314885,3039795866,151914247,908333586,2602270848,1038082786,651029483,1766729511,3447698098,2682942837,454166793,2652734339,1951935532,775166490,758520603,3000790638,4004797018,4217086112,4137964114,1299594043,1639438038,3464344499,2068982057,1054729187,1901997871,2534638724,4121318227,1757008337,0,750906861,1614815264,535035132,3363418545,3988151131,3201591914,1183697867,3647454910,1265776953,3734260298,3566750796,3903871064,1250283471,1807470800,717615087,3847203498,384695291,3313910595,3617213773,1432761139,2484176261,3481945413,283769337,100925954,2180939647,4037038160,1148730428,3123027871,3813386408,4087501137,4267549603,3229630528,2315620239,2906624658,3156319645,1215313976,82966005,3747855548,3245848246,1974459098,1665278241,807407632,451280895,251524083,1841287890,1283575245,337120268,891687699,801369324,3787349855,2721421207,3431482436,959321879,1469301956,4065699751,2197585534,1199193405,2898814052,3887750493,724703513,2514908019,2696962144,2551808385,3516813135,2141445340,1715741218,2119445034,2872807568,2198571144,3398190662,700968686,3547052216,1009259540,2041044702,3803995742,487983883,1991105499,1004265696,1449407026,1316239930,504629770,3683797321,168560134,1816667172,3837287516,1570751170,1857934291,4014189740,2797888098,2822345105,2754712981,936633572,2347923833,852879335,1133234376,1500395319,3084545389,2348912013,1689376213,3533459022,3762923945,3034082412,4205598294,133428468,634383082,2949277029,2398386810,3913789102,403703816,3580869306,2297460856,1867130149,1918643758,607656988,4049053350,3346248884,1368901318,600565992,2090982877,2632479860,557719327,3717614411,3697393085,2249034635,2232388234,2430627952,1115438654,3295786421,2865522278,3633334344,84280067,33027830,303828494,2747425121,1600795957,4188952407,3496589753,2434238086,1486471617,658119965,3106381470,953803233,334231800,3005978776,857870609,3151128937,1890179545,2298973838,2805175444,3056442267,574365214,2450884487,550103529,1233637070,4289353045,2018519080,2057691103,2399374476,4166623649,2148108681,387583245,3664101311,836232934,3330556482,3100665960,3280093505,2955516313,2002398509,287182607,3413881008,4238890068,3597515707,975967766],t.t)
B.q=s([1116352408,1899447441,3049323471,3921009573,961987163,1508970993,2453635748,2870763221,3624381080,310598401,607225278,1426881987,1925078388,2162078206,2614888103,3248222580,3835390401,4022224774,264347078,604807628,770255983,1249150122,1555081692,1996064986,2554220882,2821834349,2952996808,3210313671,3336571891,3584528711,113926993,338241895,666307205,773529912,1294757372,1396182291,1695183700,1986661051,2177026350,2456956037,2730485921,2820302411,3259730800,3345764771,3516065817,3600352804,4094571909,275423344,430227734,506948616,659060556,883997877,958139571,1322822218,1537002063,1747873779,1955562222,2024104815,2227730452,2361852424,2428436474,2756734187,3204031479,3329325298],t.t)
B.aT=s([0,0,0,0,1,1,2,2,3,3,4,4,5,5,6,6,7,7,8,8,9,9,10,10,11,11,12,12,13,13],t.t)
B.aU=s([0,0,0,0,1,2,3,4,5,6,4,5],t.t)
B.dD=s([B.X],t.J)
B.dE=s([1,1,1,1,1,1,2,2,2,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,-1,-1,-1,-1,-1],t.t)
B.dF=s(["Morphology is automatic and not checked by hand; `guess:yes` finds words without an analysis of their own.","The text has remaining recognition errors.","Ecclesiastes is missing in the transcription.","Chapter and verse numbers follow Swete and can differ from the Hebrew, above all in Psalms and Jeremiah. Titles of psalms are verse 0."],t.s)
B.dS=s(["Masc","Fem","Fem,Masc"],t.s)
B.h3=new A.m("Gender",B.dS)
B.dm=s(["Sing","Plur","Plur,Sing","Dual","Dual,Plur"],t.s)
B.fH=new A.m("Number",B.dm)
B.dO=s(["1","2","3","1,2,3"],t.s)
B.fC=new A.m("Person",B.dO)
B.dL=s(["Past","Fut","Pres","Imp"],t.s)
B.fM=new A.m("Tense",B.dL)
B.dG=s([B.h3,B.fH,B.fC,B.fM],A.ap("p<+(c,h<c>)>"))
B.fE=new A.m(5,0)
B.fX=new A.m(0.2,0.08)
B.dH=s([B.fE,B.fX],A.ap("p<+(u,u)>"))
B.dI=s(["upos","Tense","VerbForm","Voice","Case","Gender","Number","Degree","Mood","Person","Aspect","Definite","PronType","Polarity","Poss","Reflex"],t.s)
B.fK=new A.m("(?<=i)ch(?=i)","h")
B.fT=new A.m("ae|oe","e")
B.hb=new A.m("w","uu")
B.bj=new A.m("y","i")
B.h5=new A.m("ph","f")
B.fP=new A.m("h","")
B.fW=new A.m("t(?=i[aeou])","c")
B.h0=new A.m("k","c")
B.fQ=new A.m("mp(?=[nst])","m")
B.fS=new A.m("n(?=[mpb])","m")
B.fR=new A.m("^ad(?=[cfglnprst])","a")
B.h6=new A.m("^in(?=[lr])","i")
B.fN=new A.m("^con(?=[lr])","co")
B.hf=new A.m("xs","x")
B.dJ=s([B.X,B.fK,B.fT,B.hb,B.bj,B.h5,B.fP,B.fW,B.h0,B.fQ,B.fS,B.fR,B.h6,B.fN,B.hf],t.J)
B.z=s([0,79764919,159529838,222504665,319059676,398814059,445009330,507990021,638119352,583659535,797628118,726387553,890018660,835552979,1015980042,944750013,1276238704,1221641927,1167319070,1095957929,1595256236,1540665371,1452775106,1381403509,1780037320,1859660671,1671105958,1733955601,2031960084,2111593891,1889500026,1952343757,2552477408,2632100695,2443283854,2506133561,2334638140,2414271883,2191915858,2254759653,3190512472,3135915759,3081330742,3009969537,2905550212,2850959411,2762807018,2691435357,3560074640,3505614887,3719321342,3648080713,3342211916,3287746299,3467911202,3396681109,4063920168,4143685023,4223187782,4286162673,3779000052,3858754371,3904687514,3967668269,881225847,809987520,1023691545,969234094,662832811,591600412,771767749,717299826,311336399,374308984,453813921,533576470,25881363,88864420,134795389,214552010,2023205639,2086057648,1897238633,1976864222,1804852699,1867694188,1645340341,1724971778,1587496639,1516133128,1461550545,1406951526,1302016099,1230646740,1142491917,1087903418,2896545431,2825181984,2770861561,2716262478,3215044683,3143675388,3055782693,3001194130,2326604591,2389456536,2200899649,2280525302,2578013683,2640855108,2418763421,2498394922,3769900519,3832873040,3912640137,3992402750,4088425275,4151408268,4197601365,4277358050,3334271071,3263032808,3476998961,3422541446,3585640067,3514407732,3694837229,3640369242,1762451694,1842216281,1619975040,1682949687,2047383090,2127137669,1938468188,2001449195,1325665622,1271206113,1183200824,1111960463,1543535498,1489069629,1434599652,1363369299,622672798,568075817,748617968,677256519,907627842,853037301,1067152940,995781531,51762726,131386257,177728840,240578815,269590778,349224269,429104020,491947555,4046411278,4126034873,4172115296,4234965207,3794477266,3874110821,3953728444,4016571915,3609705398,3555108353,3735388376,3664026991,3290680682,3236090077,3449943556,3378572211,3174993278,3120533705,3032266256,2961025959,2923101090,2868635157,2813903052,2742672763,2604032198,2683796849,2461293480,2524268063,2284983834,2364738477,2175806836,2238787779,1569362073,1498123566,1409854455,1355396672,1317987909,1246755826,1192025387,1137557660,2072149281,2135122070,1912620623,1992383480,1753615357,1816598090,1627664531,1707420964,295390185,358241886,404320391,483945776,43990325,106832002,186451547,266083308,932423249,861060070,1041341759,986742920,613929101,542559546,756411363,701822548,3316196985,3244833742,3425377559,3370778784,3601682597,3530312978,3744426955,3689838204,3819031489,3881883254,3928223919,4007849240,4037393693,4100235434,4180117107,4259748804,2310601993,2373574846,2151335527,2231098320,2596047829,2659030626,2470359227,2550115596,2947551409,2876312838,2788305887,2733848168,3165939309,3094707162,3040238851,2985771188],t.t)
B.dK=s([23,114,69,56,80,144],t.t)
B.hk=new A.aD(1,1,0)
B.hl=new A.aD(1,2,2)
B.ho=new A.aD(2,1,2)
B.hm=new A.aD(1,3,4)
B.hq=new A.aD(3,1,4)
B.hp=new A.aD(2,2,4)
B.hn=new A.aD(1,4,6)
B.hr=new A.aD(4,1,6)
B.hj=new A.aD(1,0,5)
B.hh=new A.aD(0,1,5)
B.ac=s([B.hk,B.hl,B.ho,B.hm,B.hq,B.hp,B.hn,B.hr,B.hj,B.hh],A.ap("p<+(b,b,u)>"))
B.an=new A.bI(0,"litLit")
B.ij=new A.bI(1,"matchLitLit")
B.ik=new A.bI(2,"repLitLit")
B.il=new A.bI(3,"shortRepLitLit")
B.im=new A.bI(4,"matchLit")
B.io=new A.bI(5,"repLit")
B.ip=new A.bI(6,"shortRepLit")
B.bv=new A.bI(7,"litMatch")
B.bw=new A.bI(8,"litLongRep")
B.bx=new A.bI(9,"litShortRep")
B.bu=new A.bI(10,"nonLitMatch")
B.ao=new A.bI(11,"nonLitRep")
B.aV=s([B.an,B.ij,B.ik,B.il,B.im,B.io,B.ip,B.bv,B.bw,B.bx,B.bu,B.ao],A.ap("p<bI>"))
B.E=s([1671808611,2089089148,2006576759,2072901243,4061003762,1807603307,1873927791,3310653893,810573872,16974337,1739181671,729634347,4263110654,3613570519,2883997099,1989864566,3393556426,2191335298,3376449993,2106063485,4195741690,1508618841,1204391495,4027317232,2917941677,3563566036,2734514082,2951366063,2629772188,2767672228,1922491506,3227229120,3082974647,4246528509,2477669779,644500518,911895606,1061256767,4144166391,3427763148,878471220,2784252325,3845444069,4043897329,1905517169,3631459288,827548209,356461077,67897348,3344078279,593839651,3277757891,405286936,2527147926,84871685,2595565466,118033927,305538066,2157648768,3795705826,3945188843,661212711,2999812018,1973414517,152769033,2208177539,745822252,439235610,455947803,1857215598,1525593178,2700827552,1391895634,994932283,3596728278,3016654259,695947817,3812548067,795958831,2224493444,1408607827,3513301457,0,3979133421,543178784,4229948412,2982705585,1542305371,1790891114,3410398667,3201918910,961245753,1256100938,1289001036,1491644504,3477767631,3496721360,4012557807,2867154858,4212583931,1137018435,1305975373,861234739,2241073541,1171229253,4178635257,33948674,2139225727,1357946960,1011120188,2679776671,2833468328,1374921297,2751356323,1086357568,2408187279,2460827538,2646352285,944271416,4110742005,3168756668,3066132406,3665145818,560153121,271589392,4279952895,4077846003,3530407890,3444343245,202643468,322250259,3962553324,1608629855,2543990167,1154254916,389623319,3294073796,2817676711,2122513534,1028094525,1689045092,1575467613,422261273,1939203699,1621147744,2174228865,1339137615,3699352540,577127458,712922154,2427141008,2290289544,1187679302,3995715566,3100863416,339486740,3732514782,1591917662,186455563,3681988059,3762019296,844522546,978220090,169743370,1239126601,101321734,611076132,1558493276,3260915650,3547250131,2901361580,1655096418,2443721105,2510565781,3828863972,2039214713,3878868455,3359869896,928607799,1840765549,2374762893,3580146133,1322425422,2850048425,1823791212,1459268694,4094161908,3928346602,1706019429,2056189050,2934523822,135794696,3134549946,2022240376,628050469,779246638,472135708,2800834470,3032970164,3327236038,3894660072,3715932637,1956440180,522272287,1272813131,3185336765,2340818315,2323976074,1888542832,1044544574,3049550261,1722469478,1222152264,50660867,4127324150,236067854,1638122081,895445557,1475980887,3117443513,2257655686,3243809217,489110045,2662934430,3778599393,4162055160,2561878936,288563729,1773916777,3648039385,2391345038,2493985684,2612407707,505560094,2274497927,3911240169,3460925390,1442818645,678973480,3749357023,2358182796,2717407649,2306869641,219617805,3218761151,3862026214,1120306242,1756942440,1103331905,2578459033,762796589,252780047,2966125488,1425844308,3151392187,372911126],t.t)
B.dM=s([3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31,32,33,34,35,37,39,41,43,47,51,59,67,83,99,131,259,515,1027,2051,4099,8195,16387,32771,65539],t.t)
B.dN=s(["Many definitions were translated by a machine."],t.s)
B.r=s([99,124,119,123,242,107,111,197,48,1,103,43,254,215,171,118,202,130,201,125,250,89,71,240,173,212,162,175,156,164,114,192,183,253,147,38,54,63,247,204,52,165,229,241,113,216,49,21,4,199,35,195,24,150,5,154,7,18,128,226,235,39,178,117,9,131,44,26,27,110,90,160,82,59,214,179,41,227,47,132,83,209,0,237,32,252,177,91,106,203,190,57,74,76,88,207,208,239,170,251,67,77,51,133,69,249,2,127,80,60,159,168,81,163,64,143,146,157,56,245,188,182,218,33,16,255,243,210,205,12,19,236,95,151,68,23,196,167,126,61,100,93,25,115,96,129,79,220,34,42,144,136,70,238,184,20,222,94,11,219,224,50,58,10,73,6,36,92,194,211,172,98,145,149,228,121,231,200,55,109,141,213,78,169,108,86,244,234,101,122,174,8,186,120,37,46,28,166,180,198,232,221,116,31,75,189,139,138,112,62,181,102,72,3,246,14,97,53,87,185,134,193,29,158,225,248,152,17,105,217,142,148,155,30,135,233,206,85,40,223,140,161,137,13,191,230,66,104,65,153,45,15,176,84,187,22],t.t)
B.h7=new A.m("\u0621","")
B.fF=new A.m("(?<=.)\u0627","")
B.dP=s([B.h7,B.fF],t.J)
B.o=s([3328402341,4168907908,4000806809,4135287693,4294111757,3597364157,3731845041,2445657428,1613770832,33620227,3462883241,1445669757,3892248089,3050821474,1303096294,3967186586,2412431941,528646813,2311702848,4202528135,4026202645,2992200171,2387036105,4226871307,1101901292,3017069671,1604494077,1169141738,597466303,1403299063,3832705686,2613100635,1974974402,3791519004,1033081774,1277568618,1815492186,2118074177,4126668546,2211236943,1748251740,1369810420,3521504564,4193382664,3799085459,2883115123,1647391059,706024767,134480908,2512897874,1176707941,2646852446,806885416,932615841,168101135,798661301,235341577,605164086,461406363,3756188221,3454790438,1311188841,2142417613,3933566367,302582043,495158174,1479289972,874125870,907746093,3698224818,3025820398,1537253627,2756858614,1983593293,3084310113,2108928974,1378429307,3722699582,1580150641,327451799,2790478837,3117535592,0,3253595436,1075847264,3825007647,2041688520,3059440621,3563743934,2378943302,1740553945,1916352843,2487896798,2555137236,2958579944,2244988746,3151024235,3320835882,1336584933,3992714006,2252555205,2588757463,1714631509,293963156,2319795663,3925473552,67240454,4269768577,2689618160,2017213508,631218106,1269344483,2723238387,1571005438,2151694528,93294474,1066570413,563977660,1882732616,4059428100,1673313503,2008463041,2950355573,1109467491,537923632,3858759450,4260623118,3218264685,2177748300,403442708,638784309,3287084079,3193921505,899127202,2286175436,773265209,2479146071,1437050866,4236148354,2050833735,3362022572,3126681063,840505643,3866325909,3227541664,427917720,2655997905,2749160575,1143087718,1412049534,999329963,193497219,2353415882,3354324521,1807268051,672404540,2816401017,3160301282,369822493,2916866934,3688947771,1681011286,1949973070,336202270,2454276571,201721354,1210328172,3093060836,2680341085,3184776046,1135389935,3294782118,965841320,831886756,3554993207,4068047243,3588745010,2345191491,1849112409,3664604599,26054028,2983581028,2622377682,1235855840,3630984372,2891339514,4092916743,3488279077,3395642799,4101667470,1202630377,268961816,1874508501,4034427016,1243948399,1546530418,941366308,1470539505,1941222599,2546386513,3421038627,2715671932,3899946140,1042226977,2521517021,1639824860,227249030,260737669,3765465232,2084453954,1907733956,3429263018,2420656344,100860677,4160157185,470683154,3261161891,1781871967,2924959737,1773779408,394692241,2579611992,974986535,664706745,3655459128,3958962195,731420851,571543859,3530123707,2849626480,126783113,865375399,765172662,1008606754,361203602,3387549984,2278477385,2857719295,1344809080,2782912378,59542671,1503764984,160008576,437062935,1707065306,3622233649,2218934982,3496503480,2185314755,697932208,1512910199,504303377,2075177163,2824099068,1841019862,739644986],t.t)
B.aW=s(["nsubj","nsubj:cop","punct","mark","mark:q","case","case:gen","case:acc","fixed","obl","det","amod","acl:relcl","nmod","cc","conj","root","compound:smixut","cop","compound:affix","advmod","nummod","appos","nsubj:pass","nmod:poss","xcomp","obj","aux","parataxis","advcl","ccomp","csubj","acl","obl:tmod","csubj:pass","dep","dislocated","nmod:tmod","nmod:npmod","flat","obl:npmod","goeswith","reparandum","orphan","list","discourse","iobj","vocative","expl","flat:name"],t.s)
B.A=s([619,720,127,481,931,816,813,233,566,247,985,724,205,454,863,491,741,242,949,214,733,859,335,708,621,574,73,654,730,472,419,436,278,496,867,210,399,680,480,51,878,465,811,169,869,675,611,697,867,561,862,687,507,283,482,129,807,591,733,623,150,238,59,379,684,877,625,169,643,105,170,607,520,932,727,476,693,425,174,647,73,122,335,530,442,853,695,249,445,515,909,545,703,919,874,474,882,500,594,612,641,801,220,162,819,984,589,513,495,799,161,604,958,533,221,400,386,867,600,782,382,596,414,171,516,375,682,485,911,276,98,553,163,354,666,933,424,341,533,870,227,730,475,186,263,647,537,686,600,224,469,68,770,919,190,373,294,822,808,206,184,943,795,384,383,461,404,758,839,887,715,67,618,276,204,918,873,777,604,560,951,160,578,722,79,804,96,409,713,940,652,934,970,447,318,353,859,672,112,785,645,863,803,350,139,93,354,99,820,908,609,772,154,274,580,184,79,626,630,742,653,282,762,623,680,81,927,626,789,125,411,521,938,300,821,78,343,175,128,250,170,774,972,275,999,639,495,78,352,126,857,956,358,619,580,124,737,594,701,612,669,112,134,694,363,992,809,743,168,974,944,375,748,52,600,747,642,182,862,81,344,805,988,739,511,655,814,334,249,515,897,955,664,981,649,113,974,459,893,228,433,837,553,268,926,240,102,654,459,51,686,754,806,760,493,403,415,394,687,700,946,670,656,610,738,392,760,799,887,653,978,321,576,617,626,502,894,679,243,440,680,879,194,572,640,724,926,56,204,700,707,151,457,449,797,195,791,558,945,679,297,59,87,824,713,663,412,693,342,606,134,108,571,364,631,212,174,643,304,329,343,97,430,751,497,314,983,374,822,928,140,206,73,263,980,736,876,478,430,305,170,514,364,692,829,82,855,953,676,246,369,970,294,750,807,827,150,790,288,923,804,378,215,828,592,281,565,555,710,82,896,831,547,261,524,462,293,465,502,56,661,821,976,991,658,869,905,758,745,193,768,550,608,933,378,286,215,979,792,961,61,688,793,644,986,403,106,366,905,644,372,567,466,434,645,210,389,550,919,135,780,773,635,389,707,100,626,958,165,504,920,176,193,713,857,265,203,50,668,108,645,990,626,197,510,357,358,850,858,364,936,638],t.t)
B.dR=s(["Work in progress: some articles are only outlines, and words in Arabic, Syriac and other scripts are often missing."],t.s)
B.w=s([192,65,768,1,193,65,769,1,194,65,770,1,195,65,771,1,196,65,776,1,197,65,778,1,199,67,807,1,200,69,768,1,201,69,769,1,202,69,770,1,203,69,776,1,204,73,768,1,205,73,769,1,206,73,770,1,207,73,776,1,209,78,771,1,210,79,768,1,211,79,769,1,212,79,770,1,213,79,771,1,214,79,776,1,217,85,768,1,218,85,769,1,219,85,770,1,220,85,776,1,221,89,769,1,224,97,768,1,225,97,769,1,226,97,770,1,227,97,771,1,228,97,776,1,229,97,778,1,231,99,807,1,232,101,768,1,233,101,769,1,234,101,770,1,235,101,776,1,236,105,768,1,237,105,769,1,238,105,770,1,239,105,776,1,241,110,771,1,242,111,768,1,243,111,769,1,244,111,770,1,245,111,771,1,246,111,776,1,249,117,768,1,250,117,769,1,251,117,770,1,252,117,776,1,253,121,769,1,255,121,776,1,256,65,772,1,257,97,772,1,258,65,774,1,259,97,774,1,260,65,808,1,261,97,808,1,262,67,769,1,263,99,769,1,264,67,770,1,265,99,770,1,266,67,775,1,267,99,775,1,268,67,780,1,269,99,780,1,270,68,780,1,271,100,780,1,274,69,772,1,275,101,772,1,276,69,774,1,277,101,774,1,278,69,775,1,279,101,775,1,280,69,808,1,281,101,808,1,282,69,780,1,283,101,780,1,284,71,770,1,285,103,770,1,286,71,774,1,287,103,774,1,288,71,775,1,289,103,775,1,290,71,807,1,291,103,807,1,292,72,770,1,293,104,770,1,296,73,771,1,297,105,771,1,298,73,772,1,299,105,772,1,300,73,774,1,301,105,774,1,302,73,808,1,303,105,808,1,304,73,775,1,308,74,770,1,309,106,770,1,310,75,807,1,311,107,807,1,313,76,769,1,314,108,769,1,315,76,807,1,316,108,807,1,317,76,780,1,318,108,780,1,323,78,769,1,324,110,769,1,325,78,807,1,326,110,807,1,327,78,780,1,328,110,780,1,332,79,772,1,333,111,772,1,334,79,774,1,335,111,774,1,336,79,779,1,337,111,779,1,340,82,769,1,341,114,769,1,342,82,807,1,343,114,807,1,344,82,780,1,345,114,780,1,346,83,769,1,347,115,769,1,348,83,770,1,349,115,770,1,350,83,807,1,351,115,807,1,352,83,780,1,353,115,780,1,354,84,807,1,355,116,807,1,356,84,780,1,357,116,780,1,360,85,771,1,361,117,771,1,362,85,772,1,363,117,772,1,364,85,774,1,365,117,774,1,366,85,778,1,367,117,778,1,368,85,779,1,369,117,779,1,370,85,808,1,371,117,808,1,372,87,770,1,373,119,770,1,374,89,770,1,375,121,770,1,376,89,776,1,377,90,769,1,378,122,769,1,379,90,775,1,380,122,775,1,381,90,780,1,382,122,780,1,416,79,795,1,417,111,795,1,431,85,795,1,432,117,795,1,461,65,780,1,462,97,780,1,463,73,780,1,464,105,780,1,465,79,780,1,466,111,780,1,467,85,780,1,468,117,780,1,469,220,772,1,470,252,772,1,471,220,769,1,472,252,769,1,473,220,780,1,474,252,780,1,475,220,768,1,476,252,768,1,478,196,772,1,479,228,772,1,480,550,772,1,481,551,772,1,482,198,772,1,483,230,772,1,486,71,780,1,487,103,780,1,488,75,780,1,489,107,780,1,490,79,808,1,491,111,808,1,492,490,772,1,493,491,772,1,494,439,780,1,495,658,780,1,496,106,780,1,500,71,769,1,501,103,769,1,504,78,768,1,505,110,768,1,506,197,769,1,507,229,769,1,508,198,769,1,509,230,769,1,510,216,769,1,511,248,769,1,512,65,783,1,513,97,783,1,514,65,785,1,515,97,785,1,516,69,783,1,517,101,783,1,518,69,785,1,519,101,785,1,520,73,783,1,521,105,783,1,522,73,785,1,523,105,785,1,524,79,783,1,525,111,783,1,526,79,785,1,527,111,785,1,528,82,783,1,529,114,783,1,530,82,785,1,531,114,785,1,532,85,783,1,533,117,783,1,534,85,785,1,535,117,785,1,536,83,806,1,537,115,806,1,538,84,806,1,539,116,806,1,542,72,780,1,543,104,780,1,550,65,775,1,551,97,775,1,552,69,807,1,553,101,807,1,554,214,772,1,555,246,772,1,556,213,772,1,557,245,772,1,558,79,775,1,559,111,775,1,560,558,772,1,561,559,772,1,562,89,772,1,563,121,772,1,836,776,769,0,901,168,769,1,902,913,769,1,904,917,769,1,905,919,769,1,906,921,769,1,908,927,769,1,910,933,769,1,911,937,769,1,912,970,769,1,938,921,776,1,939,933,776,1,940,945,769,1,941,949,769,1,942,951,769,1,943,953,769,1,944,971,769,1,970,953,776,1,971,965,776,1,972,959,769,1,973,965,769,1,974,969,769,1,979,978,769,1,980,978,776,1,1024,1045,768,1,1025,1045,776,1,1027,1043,769,1,1031,1030,776,1,1036,1050,769,1,1037,1048,768,1,1038,1059,774,1,1049,1048,774,1,1081,1080,774,1,1104,1077,768,1,1105,1077,776,1,1107,1075,769,1,1111,1110,776,1,1116,1082,769,1,1117,1080,768,1,1118,1091,774,1,1142,1140,783,1,1143,1141,783,1,1217,1046,774,1,1218,1078,774,1,1232,1040,774,1,1233,1072,774,1,1234,1040,776,1,1235,1072,776,1,1238,1045,774,1,1239,1077,774,1,1242,1240,776,1,1243,1241,776,1,1244,1046,776,1,1245,1078,776,1,1246,1047,776,1,1247,1079,776,1,1250,1048,772,1,1251,1080,772,1,1252,1048,776,1,1253,1080,776,1,1254,1054,776,1,1255,1086,776,1,1258,1256,776,1,1259,1257,776,1,1260,1069,776,1,1261,1101,776,1,1262,1059,772,1,1263,1091,772,1,1264,1059,776,1,1265,1091,776,1,1266,1059,779,1,1267,1091,779,1,1268,1063,776,1,1269,1095,776,1,1272,1067,776,1,1273,1099,776,1,1570,1575,1619,1,1571,1575,1620,1,1572,1608,1620,1,1573,1575,1621,1,1574,1610,1620,1,1728,1749,1620,1,1730,1729,1620,1,1747,1746,1620,1,2345,2344,2364,1,2353,2352,2364,1,2356,2355,2364,1,2392,2325,2364,0,2393,2326,2364,0,2394,2327,2364,0,2395,2332,2364,0,2396,2337,2364,0,2397,2338,2364,0,2398,2347,2364,0,2399,2351,2364,0,2507,2503,2494,1,2508,2503,2519,1,2524,2465,2492,0,2525,2466,2492,0,2527,2479,2492,0,2611,2610,2620,0,2614,2616,2620,0,2649,2582,2620,0,2650,2583,2620,0,2651,2588,2620,0,2654,2603,2620,0,2888,2887,2902,1,2891,2887,2878,1,2892,2887,2903,1,2908,2849,2876,0,2909,2850,2876,0,2964,2962,3031,1,3018,3014,3006,1,3019,3015,3006,1,3020,3014,3031,1,3144,3142,3158,1,3264,3263,3285,1,3271,3270,3285,1,3272,3270,3286,1,3274,3270,3266,1,3275,3274,3285,1,3402,3398,3390,1,3403,3399,3390,1,3404,3398,3415,1,3546,3545,3530,1,3548,3545,3535,1,3549,3548,3530,1,3550,3545,3551,1,3907,3906,4023,0,3917,3916,4023,0,3922,3921,4023,0,3927,3926,4023,0,3932,3931,4023,0,3945,3904,4021,0,3955,3953,3954,0,3957,3953,3956,0,3958,4018,3968,0,3960,4019,3968,0,3969,3953,3968,0,3987,3986,4023,0,3997,3996,4023,0,4002,4001,4023,0,4007,4006,4023,0,4012,4011,4023,0,4025,3984,4021,0,4134,4133,4142,1,6918,6917,6965,1,6920,6919,6965,1,6922,6921,6965,1,6924,6923,6965,1,6926,6925,6965,1,6930,6929,6965,1,6971,6970,6965,1,6973,6972,6965,1,6976,6974,6965,1,6977,6975,6965,1,6979,6978,6965,1,7680,65,805,1,7681,97,805,1,7682,66,775,1,7683,98,775,1,7684,66,803,1,7685,98,803,1,7686,66,817,1,7687,98,817,1,7688,199,769,1,7689,231,769,1,7690,68,775,1,7691,100,775,1,7692,68,803,1,7693,100,803,1,7694,68,817,1,7695,100,817,1,7696,68,807,1,7697,100,807,1,7698,68,813,1,7699,100,813,1,7700,274,768,1,7701,275,768,1,7702,274,769,1,7703,275,769,1,7704,69,813,1,7705,101,813,1,7706,69,816,1,7707,101,816,1,7708,552,774,1,7709,553,774,1,7710,70,775,1,7711,102,775,1,7712,71,772,1,7713,103,772,1,7714,72,775,1,7715,104,775,1,7716,72,803,1,7717,104,803,1,7718,72,776,1,7719,104,776,1,7720,72,807,1,7721,104,807,1,7722,72,814,1,7723,104,814,1,7724,73,816,1,7725,105,816,1,7726,207,769,1,7727,239,769,1,7728,75,769,1,7729,107,769,1,7730,75,803,1,7731,107,803,1,7732,75,817,1,7733,107,817,1,7734,76,803,1,7735,108,803,1,7736,7734,772,1,7737,7735,772,1,7738,76,817,1,7739,108,817,1,7740,76,813,1,7741,108,813,1,7742,77,769,1,7743,109,769,1,7744,77,775,1,7745,109,775,1,7746,77,803,1,7747,109,803,1,7748,78,775,1,7749,110,775,1,7750,78,803,1,7751,110,803,1,7752,78,817,1,7753,110,817,1,7754,78,813,1,7755,110,813,1,7756,213,769,1,7757,245,769,1,7758,213,776,1,7759,245,776,1,7760,332,768,1,7761,333,768,1,7762,332,769,1,7763,333,769,1,7764,80,769,1,7765,112,769,1,7766,80,775,1,7767,112,775,1,7768,82,775,1,7769,114,775,1,7770,82,803,1,7771,114,803,1,7772,7770,772,1,7773,7771,772,1,7774,82,817,1,7775,114,817,1,7776,83,775,1,7777,115,775,1,7778,83,803,1,7779,115,803,1,7780,346,775,1,7781,347,775,1,7782,352,775,1,7783,353,775,1,7784,7778,775,1,7785,7779,775,1,7786,84,775,1,7787,116,775,1,7788,84,803,1,7789,116,803,1,7790,84,817,1,7791,116,817,1,7792,84,813,1,7793,116,813,1,7794,85,804,1,7795,117,804,1,7796,85,816,1,7797,117,816,1,7798,85,813,1,7799,117,813,1,7800,360,769,1,7801,361,769,1,7802,362,776,1,7803,363,776,1,7804,86,771,1,7805,118,771,1,7806,86,803,1,7807,118,803,1,7808,87,768,1,7809,119,768,1,7810,87,769,1,7811,119,769,1,7812,87,776,1,7813,119,776,1,7814,87,775,1,7815,119,775,1,7816,87,803,1,7817,119,803,1,7818,88,775,1,7819,120,775,1,7820,88,776,1,7821,120,776,1,7822,89,775,1,7823,121,775,1,7824,90,770,1,7825,122,770,1,7826,90,803,1,7827,122,803,1,7828,90,817,1,7829,122,817,1,7830,104,817,1,7831,116,776,1,7832,119,778,1,7833,121,778,1,7835,383,775,1,7840,65,803,1,7841,97,803,1,7842,65,777,1,7843,97,777,1,7844,194,769,1,7845,226,769,1,7846,194,768,1,7847,226,768,1,7848,194,777,1,7849,226,777,1,7850,194,771,1,7851,226,771,1,7852,7840,770,1,7853,7841,770,1,7854,258,769,1,7855,259,769,1,7856,258,768,1,7857,259,768,1,7858,258,777,1,7859,259,777,1,7860,258,771,1,7861,259,771,1,7862,7840,774,1,7863,7841,774,1,7864,69,803,1,7865,101,803,1,7866,69,777,1,7867,101,777,1,7868,69,771,1,7869,101,771,1,7870,202,769,1,7871,234,769,1,7872,202,768,1,7873,234,768,1,7874,202,777,1,7875,234,777,1,7876,202,771,1,7877,234,771,1,7878,7864,770,1,7879,7865,770,1,7880,73,777,1,7881,105,777,1,7882,73,803,1,7883,105,803,1,7884,79,803,1,7885,111,803,1,7886,79,777,1,7887,111,777,1,7888,212,769,1,7889,244,769,1,7890,212,768,1,7891,244,768,1,7892,212,777,1,7893,244,777,1,7894,212,771,1,7895,244,771,1,7896,7884,770,1,7897,7885,770,1,7898,416,769,1,7899,417,769,1,7900,416,768,1,7901,417,768,1,7902,416,777,1,7903,417,777,1,7904,416,771,1,7905,417,771,1,7906,416,803,1,7907,417,803,1,7908,85,803,1,7909,117,803,1,7910,85,777,1,7911,117,777,1,7912,431,769,1,7913,432,769,1,7914,431,768,1,7915,432,768,1,7916,431,777,1,7917,432,777,1,7918,431,771,1,7919,432,771,1,7920,431,803,1,7921,432,803,1,7922,89,768,1,7923,121,768,1,7924,89,803,1,7925,121,803,1,7926,89,777,1,7927,121,777,1,7928,89,771,1,7929,121,771,1,7936,945,787,1,7937,945,788,1,7938,7936,768,1,7939,7937,768,1,7940,7936,769,1,7941,7937,769,1,7942,7936,834,1,7943,7937,834,1,7944,913,787,1,7945,913,788,1,7946,7944,768,1,7947,7945,768,1,7948,7944,769,1,7949,7945,769,1,7950,7944,834,1,7951,7945,834,1,7952,949,787,1,7953,949,788,1,7954,7952,768,1,7955,7953,768,1,7956,7952,769,1,7957,7953,769,1,7960,917,787,1,7961,917,788,1,7962,7960,768,1,7963,7961,768,1,7964,7960,769,1,7965,7961,769,1,7968,951,787,1,7969,951,788,1,7970,7968,768,1,7971,7969,768,1,7972,7968,769,1,7973,7969,769,1,7974,7968,834,1,7975,7969,834,1,7976,919,787,1,7977,919,788,1,7978,7976,768,1,7979,7977,768,1,7980,7976,769,1,7981,7977,769,1,7982,7976,834,1,7983,7977,834,1,7984,953,787,1,7985,953,788,1,7986,7984,768,1,7987,7985,768,1,7988,7984,769,1,7989,7985,769,1,7990,7984,834,1,7991,7985,834,1,7992,921,787,1,7993,921,788,1,7994,7992,768,1,7995,7993,768,1,7996,7992,769,1,7997,7993,769,1,7998,7992,834,1,7999,7993,834,1,8000,959,787,1,8001,959,788,1,8002,8000,768,1,8003,8001,768,1,8004,8000,769,1,8005,8001,769,1,8008,927,787,1,8009,927,788,1,8010,8008,768,1,8011,8009,768,1,8012,8008,769,1,8013,8009,769,1,8016,965,787,1,8017,965,788,1,8018,8016,768,1,8019,8017,768,1,8020,8016,769,1,8021,8017,769,1,8022,8016,834,1,8023,8017,834,1,8025,933,788,1,8027,8025,768,1,8029,8025,769,1,8031,8025,834,1,8032,969,787,1,8033,969,788,1,8034,8032,768,1,8035,8033,768,1,8036,8032,769,1,8037,8033,769,1,8038,8032,834,1,8039,8033,834,1,8040,937,787,1,8041,937,788,1,8042,8040,768,1,8043,8041,768,1,8044,8040,769,1,8045,8041,769,1,8046,8040,834,1,8047,8041,834,1,8048,945,768,1,8050,949,768,1,8052,951,768,1,8054,953,768,1,8056,959,768,1,8058,965,768,1,8060,969,768,1,8064,7936,837,1,8065,7937,837,1,8066,7938,837,1,8067,7939,837,1,8068,7940,837,1,8069,7941,837,1,8070,7942,837,1,8071,7943,837,1,8072,7944,837,1,8073,7945,837,1,8074,7946,837,1,8075,7947,837,1,8076,7948,837,1,8077,7949,837,1,8078,7950,837,1,8079,7951,837,1,8080,7968,837,1,8081,7969,837,1,8082,7970,837,1,8083,7971,837,1,8084,7972,837,1,8085,7973,837,1,8086,7974,837,1,8087,7975,837,1,8088,7976,837,1,8089,7977,837,1,8090,7978,837,1,8091,7979,837,1,8092,7980,837,1,8093,7981,837,1,8094,7982,837,1,8095,7983,837,1,8096,8032,837,1,8097,8033,837,1,8098,8034,837,1,8099,8035,837,1,8100,8036,837,1,8101,8037,837,1,8102,8038,837,1,8103,8039,837,1,8104,8040,837,1,8105,8041,837,1,8106,8042,837,1,8107,8043,837,1,8108,8044,837,1,8109,8045,837,1,8110,8046,837,1,8111,8047,837,1,8112,945,774,1,8113,945,772,1,8114,8048,837,1,8115,945,837,1,8116,940,837,1,8118,945,834,1,8119,8118,837,1,8120,913,774,1,8121,913,772,1,8122,913,768,1,8124,913,837,1,8129,168,834,1,8130,8052,837,1,8131,951,837,1,8132,942,837,1,8134,951,834,1,8135,8134,837,1,8136,917,768,1,8138,919,768,1,8140,919,837,1,8141,8127,768,1,8142,8127,769,1,8143,8127,834,1,8144,953,774,1,8145,953,772,1,8146,970,768,1,8150,953,834,1,8151,970,834,1,8152,921,774,1,8153,921,772,1,8154,921,768,1,8157,8190,768,1,8158,8190,769,1,8159,8190,834,1,8160,965,774,1,8161,965,772,1,8162,971,768,1,8164,961,787,1,8165,961,788,1,8166,965,834,1,8167,971,834,1,8168,933,774,1,8169,933,772,1,8170,933,768,1,8172,929,788,1,8173,168,768,1,8178,8060,837,1,8179,969,837,1,8180,974,837,1,8182,969,834,1,8183,8182,837,1,8184,927,768,1,8186,937,768,1,8188,937,837,1,8602,8592,824,1,8603,8594,824,1,8622,8596,824,1,8653,8656,824,1,8654,8660,824,1,8655,8658,824,1,8708,8707,824,1,8713,8712,824,1,8716,8715,824,1,8740,8739,824,1,8742,8741,824,1,8769,8764,824,1,8772,8771,824,1,8775,8773,824,1,8777,8776,824,1,8800,61,824,1,8802,8801,824,1,8813,8781,824,1,8814,60,824,1,8815,62,824,1,8816,8804,824,1,8817,8805,824,1,8820,8818,824,1,8821,8819,824,1,8824,8822,824,1,8825,8823,824,1,8832,8826,824,1,8833,8827,824,1,8836,8834,824,1,8837,8835,824,1,8840,8838,824,1,8841,8839,824,1,8876,8866,824,1,8877,8872,824,1,8878,8873,824,1,8879,8875,824,1,8928,8828,824,1,8929,8829,824,1,8930,8849,824,1,8931,8850,824,1,8938,8882,824,1,8939,8883,824,1,8940,8884,824,1,8941,8885,824,1,10972,10973,824,0,12364,12363,12441,1,12366,12365,12441,1,12368,12367,12441,1,12370,12369,12441,1,12372,12371,12441,1,12374,12373,12441,1,12376,12375,12441,1,12378,12377,12441,1,12380,12379,12441,1,12382,12381,12441,1,12384,12383,12441,1,12386,12385,12441,1,12389,12388,12441,1,12391,12390,12441,1,12393,12392,12441,1,12400,12399,12441,1,12401,12399,12442,1,12403,12402,12441,1,12404,12402,12442,1,12406,12405,12441,1,12407,12405,12442,1,12409,12408,12441,1,12410,12408,12442,1,12412,12411,12441,1,12413,12411,12442,1,12436,12358,12441,1,12446,12445,12441,1,12460,12459,12441,1,12462,12461,12441,1,12464,12463,12441,1,12466,12465,12441,1,12468,12467,12441,1,12470,12469,12441,1,12472,12471,12441,1,12474,12473,12441,1,12476,12475,12441,1,12478,12477,12441,1,12480,12479,12441,1,12482,12481,12441,1,12485,12484,12441,1,12487,12486,12441,1,12489,12488,12441,1,12496,12495,12441,1,12497,12495,12442,1,12499,12498,12441,1,12500,12498,12442,1,12502,12501,12441,1,12503,12501,12442,1,12505,12504,12441,1,12506,12504,12442,1,12508,12507,12441,1,12509,12507,12442,1,12532,12454,12441,1,12535,12527,12441,1,12536,12528,12441,1,12537,12529,12441,1,12538,12530,12441,1,12542,12541,12441,1,64285,1497,1460,0,64287,1522,1463,0,64298,1513,1473,0,64299,1513,1474,0,64300,64329,1473,0,64301,64329,1474,0,64302,1488,1463,0,64303,1488,1464,0,64304,1488,1468,0,64305,1489,1468,0,64306,1490,1468,0,64307,1491,1468,0,64308,1492,1468,0,64309,1493,1468,0,64310,1494,1468,0,64312,1496,1468,0,64313,1497,1468,0,64314,1498,1468,0,64315,1499,1468,0,64316,1500,1468,0,64318,1502,1468,0,64320,1504,1468,0,64321,1505,1468,0,64323,1507,1468,0,64324,1508,1468,0,64326,1510,1468,0,64327,1511,1468,0,64328,1512,1468,0,64329,1513,1468,0,64330,1514,1468,0,64331,1493,1465,0,64332,1489,1471,0,64333,1499,1471,0,64334,1508,1471,0,69786,69785,69818,1,69788,69787,69818,1,69803,69797,69818,1,69934,69937,69927,1,69935,69938,69927,1,70475,70471,70462,1,70476,70471,70487,1,70843,70841,70842,1,70844,70841,70832,1,70846,70841,70845,1,71098,71096,71087,1,71099,71097,71087,1,71992,71989,71984,1,119134,119127,119141,0,119135,119128,119141,0,119136,119135,119150,0,119137,119135,119151,0,119138,119135,119152,0,119139,119135,119153,0,119140,119135,119154,0,119227,119225,119141,0,119228,119226,119141,0,119229,119227,119150,0,119230,119228,119150,0,119231,119227,119151,0,119232,119228,119151,0],t.t)
B.iv=s([1779033703,3144134277,1013904242,2773480762,1359893119,2600822924,528734635,1541459225],t.t)
B.ad=s([832,768,833,769,835,787,884,697,894,59,903,183,8049,940,8051,941,8053,942,8055,943,8057,972,8059,973,8061,974,8123,902,8126,953,8137,904,8139,905,8147,912,8155,906,8163,944,8171,910,8174,901,8175,96,8185,908,8187,911,8189,180,8192,8194,8193,8195,8486,937,8490,75,8491,197,9001,12296,9002,12297],t.t)
B.dU=s(["Couplets are counted through the book and can differ from Nicholson."],t.s)
B.dV=s([0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,1,1,1,1,2,2,3,3,4,6,7,8,9,10,11,12,13,14,15,16],t.t)
B.e_=s([],t.qs)
B.e3=s([],t.uw)
B.dZ=s([],t.C)
B.t=s([],t.s)
B.e0=s([],t.B0)
B.e2=s([],t.uC)
B.aX=s([],t.bd)
B.aY=s([],t.ha)
B.G=s([],t.t)
B.u=s([],t.zz)
B.e1=s([],A.ap("p<~>"))
B.e=s([],t.Cf)
B.iw=s([],t.lD)
B.ix=s([],t.lx)
B.dW=s([],t.t0)
B.dX=s([],t.FE)
B.ae=s([],t.o)
B.dY=s([],t.yf)
B.e4=s(["SCONJ","DET","ADV","CCONJ","ADP","NUM"],t.s)
B.h9=new A.m("th","t")
B.fV=new A.m("dt","t")
B.fI=new A.m("ck|c(?!h)","k")
B.ha=new A.m("tz","z")
B.h1=new A.m("j(?=[^aeiou])","i")
B.hd=new A.m("^v(?=[^aeiou])","u")
B.fG=new A.m("(?<=[aeiou])w","u")
B.h8=new A.m("(?<=[aeiou])h","")
B.fY=new A.m("ie","i")
B.e5=s([B.X,B.h9,B.fV,B.fI,B.ha,B.bj,B.h1,B.hd,B.fG,B.h8,B.fY],t.J)
B.e6=s([5,5,5,5,5,5,5,5,5,5,5,5,5,5,5,5,5,5,5,5,5,5,5,5,5,5,5,5,5,5,5,5],t.t)
B.V=s(["DET","NOUN","VERB","CCONJ","ADP","PRON","PUNCT","ADJ","ADV","SCONJ","NUM","PROPN","AUX","X","INTJ","SYM"],t.s)
B.e8=s(["B-ANG","B-DUC","B-EVE","B-FAC","B-GPE","B-LOC","B-ORG","B-PER","B-WOA","B-INFORMAL","B-MISC","B-TIMEX","B-TTL","I-DUC","I-EVE","I-FAC","I-GPE","I-LOC","I-ORG","I-PER","I-WOA","I-ANG","I-INFORMAL","I-MISC","I-TIMEX","I-TTL"],t.s)
B.x=s([0,1996959894,3993919788,2567524794,124634137,1886057615,3915621685,2657392035,249268274,2044508324,3772115230,2547177864,162941995,2125561021,3887607047,2428444049,498536548,1789927666,4089016648,2227061214,450548861,1843258603,4107580753,2211677639,325883990,1684777152,4251122042,2321926636,335633487,1661365465,4195302755,2366115317,997073096,1281953886,3579855332,2724688242,1006888145,1258607687,3524101629,2768942443,901097722,1119000684,3686517206,2898065728,853044451,1172266101,3705015759,2882616665,651767980,1373503546,3369554304,3218104598,565507253,1454621731,3485111705,3099436303,671266974,1594198024,3322730930,2970347812,795835527,1483230225,3244367275,3060149565,1994146192,31158534,2563907772,4023717930,1907459465,112637215,2680153253,3904427059,2013776290,251722036,2517215374,3775830040,2137656763,141376813,2439277719,3865271297,1802195444,476864866,2238001368,4066508878,1812370925,453092731,2181625025,4111451223,1706088902,314042704,2344532202,4240017532,1658658271,366619977,2362670323,4224994405,1303535960,984961486,2747007092,3569037538,1256170817,1037604311,2765210733,3554079995,1131014506,879679996,2909243462,3663771856,1141124467,855842277,2852801631,3708648649,1342533948,654459306,3188396048,3373015174,1466479909,544179635,3110523913,3462522015,1591671054,702138776,2966460450,3352799412,1504918807,783551873,3082640443,3233442989,3988292384,2596254646,62317068,1957810842,3939845945,2647816111,81470997,1943803523,3814918930,2489596804,225274430,2053790376,3826175755,2466906013,167816743,2097651377,4027552580,2265490386,503444072,1762050814,4150417245,2154129355,426522225,1852507879,4275313526,2312317920,282753626,1742555852,4189708143,2394877945,397917763,1622183637,3604390888,2714866558,953729732,1340076626,3518719985,2797360999,1068828381,1219638859,3624741850,2936675148,906185462,1090812512,3747672003,2825379669,829329135,1181335161,3412177804,3160834842,628085408,1382605366,3423369109,3138078467,570562233,1426400815,3317316542,2998733608,733239954,1555261956,3268935591,3050360625,752459403,1541320221,2607071920,3965973030,1969922972,40735498,2617837225,3943577151,1913087877,83908371,2512341634,3803740692,2075208622,213261112,2463272603,3855990285,2094854071,198958881,2262029012,4057260610,1759359992,534414190,2176718541,4139329115,1873836001,414664567,2282248934,4279200368,1711684554,285281116,2405801727,4167216745,1634467795,376229701,2685067896,3608007406,1308918612,956543938,2808555105,3495958263,1231636301,1047427035,2932959818,3654703836,1088359270,936918e3,2847714899,3736837829,1202900863,817233897,3183342108,3401237130,1404277552,615818150,3134207493,3453421203,1423857449,601450431,3009837614,3294710456,1567103746,711928724,3020668471,3272380065,1510334235,755167117],t.t)
B.L={}
B.iN=new A.ah(B.L,0,t.M)
B.f6={de:0,en:1,nl:2,fr:3,es:4,it:5,pt:6,pl:7,ru:8,tr:9,ar:10,fa:11,id:12,ur:13}
B.iy=new A.a8(B.f6,["de","en","nl","fr","es","it","pt","pl","ru","tr","ar","fa","id","ur"],t.b)
B.hP=new A.aT("madlad",2037,"https://huggingface.co/cstr/madlad400-3b-mt-GGUF/resolve/main/madlad400-3b-mt-q4_k.gguf",!1,1)
B.fg={ar:0}
B.iH=new A.ah(B.fg,1,t.M)
B.bc={de:0}
B.iB=new A.a8(B.bc,[null],t.b)
B.hQ=new A.aT("arabic-german",87,"https://huggingface.co/cstr/opus-mt-ar-de-GGUF/resolve/main/opus-mt-ar-de-q8_0.gguf",!1,1)
B.bd={en:0}
B.iD=new A.a8(B.bd,[null],t.b)
B.i1=new A.aT("arabic-english",87,"https://huggingface.co/cstr/opus-mt-ar-en-GGUF/resolve/main/opus-mt-ar-en-q8_0.gguf",!1,1)
B.fl={la:0,grc:1,hbo:2,he:3,arc:4,syr:5,ar:6,fa:7,ota:8,got:9,cu:10,sa:11,ang:12,el:13,es:14,fr:15,frm:16,it:17,ru:18,de:19,en:20}
B.iO=new A.ah(B.fl,21,t.M)
B.fo={grc:0,hbo:1,he:2,arc:3,syr:4,got:5,cu:6,fa:7,ota:8}
B.iR=new A.ah(B.fo,9,t.M)
B.fa={de:0,en:1,nl:2}
B.iC=new A.a8(B.fa,["deu","eng","nld"],t.b)
B.hW=new A.aT("many-languages",945,"https://huggingface.co/Helsinki-NLP/opus-mt-tc-bible-big-mul-deu_eng_nld/resolve/main",!0,1)
B.iJ=new A.ah(B.bd,1,t.M)
B.i0=new A.aT("english-german",84,"https://huggingface.co/cstr/opus-mt-en-de-GGUF/resolve/main/opus-mt-en-de-q8_0.gguf",!1,1)
B.iL=new A.ah(B.bc,1,t.M)
B.i_=new A.aT("german-english",84,"https://huggingface.co/cstr/opus-mt-de-en-GGUF/resolve/main/opus-mt-de-en-q8_0.gguf",!1,1)
B.bf={fr:0}
B.iP=new A.ah(B.bf,1,t.M)
B.hK=new A.aT("french-german",86,"https://huggingface.co/cstr/opus-mt-fr-de-GGUF/resolve/main/opus-mt-fr-de-q8_0.gguf",!1,1)
B.hZ=new A.aT("french-english",85,"https://huggingface.co/cstr/opus-mt-fr-en-GGUF/resolve/main/opus-mt-fr-en-q8_0.gguf",!1,1)
B.bg={it:0}
B.iM=new A.ah(B.bg,1,t.M)
B.hM=new A.aT("italian-german",85,"https://huggingface.co/cstr/opus-mt-it-de-GGUF/resolve/main/opus-mt-it-de-q8_0.gguf",!1,1)
B.hL=new A.aT("italian-english",97,"https://huggingface.co/cstr/opus-mt-it-en-GGUF/resolve/main/opus-mt-it-en-q8_0.gguf",!1,1)
B.be={es:0}
B.iQ=new A.ah(B.be,1,t.M)
B.hV=new A.aT("spanish-german",86,"https://huggingface.co/cstr/opus-mt-es-de-GGUF/resolve/main/opus-mt-es-de-q8_0.gguf",!1,1)
B.hO=new A.aT("spanish-english",88,"https://huggingface.co/cstr/opus-mt-es-en-GGUF/resolve/main/opus-mt-es-en-q8_0.gguf",!1,1)
B.fn={he:0}
B.iI=new A.ah(B.fn,1,t.M)
B.hY=new A.aT("hebrew-german",87,"https://huggingface.co/cstr/opus-mt-he-de-GGUF/resolve/main/opus-mt-he-de-q8_0.gguf",!1,1)
B.hU=new A.aT("hebrew-english",265,"https://huggingface.co/cstr/opus-mt-tc-big-he-en-GGUF/resolve/main/opus-mt-tc-big-he-en-q8_0.gguf",!1,1)
B.iz=new A.a8(B.bf,[null],t.b)
B.i2=new A.aT("english-french",86,"https://huggingface.co/cstr/opus-mt-en-fr-GGUF/resolve/main/opus-mt-en-fr-q8_0.gguf",!1,1)
B.iA=new A.a8(B.be,[null],t.b)
B.hR=new A.aT("english-spanish",88,"https://huggingface.co/cstr/opus-mt-en-es-GGUF/resolve/main/opus-mt-en-es-q8_0.gguf",!1,1)
B.iE=new A.a8(B.bg,[null],t.b)
B.hX=new A.aT("english-italian",96,"https://huggingface.co/cstr/opus-mt-en-it-GGUF/resolve/main/opus-mt-en-it-q8_0.gguf",!1,1)
B.hN=new A.aT("german-french",86,"https://huggingface.co/cstr/opus-mt-de-fr-GGUF/resolve/main/opus-mt-de-fr-q8_0.gguf",!1,1)
B.hS=new A.aT("german-spanish",86,"https://huggingface.co/cstr/opus-mt-de-es-GGUF/resolve/main/opus-mt-de-es-q8_0.gguf",!1,1)
B.hT=new A.aT("german-italian",86,"https://huggingface.co/cstr/opus-mt-de-it-GGUF/resolve/main/opus-mt-de-it-q8_0.gguf",!1,1)
B.eO=new A.fd("meaning-large",302,"https://huggingface.co/cstr/multilingual-e5-base-GGUF/resolve/main/multilingual-e5-base-q8_0.gguf",!1,1)
B.eP=new A.fd("meaning",132,"https://huggingface.co/cstr/multilingual-e5-small-GGUF/resolve/main/multilingual-e5-small-q8_0.gguf",!1,1)
B.eU={hbo:0,he:1,arc:2}
B.iK=new A.ah(B.eU,3,t.M)
B.eN=new A.fd("meaning-hebrew",504,"https://huggingface.co/davidmsmiley/MiqraBERT/resolve/main",!0,1)
B.bI=new A.c7("words-grc",20,"https://huggingface.co/chcaa/grc_odycy_joint_sm/resolve/main/grc_odycy_joint_sm-any-py3-none-any.whl",!1,1)
B.bH=new A.c7("words-grc-classical",168,"https://crispstrobe.github.io/CrispFolio/models/grc_perseus_trf-0.0.0.zip",!1,2)
B.bJ=new A.c7("words-grc-koine",168,"https://crispstrobe.github.io/CrispFolio/models/grc_proiel_trf-3.7.5.zip",!1,2)
B.bL=new A.c7("words-grc-nt",66,"https://crispstrobe.github.io/CrispFolio/models/grc_proiel_sm-0.0.0.whl",!1,1)
B.bG=new A.c7("words-la",19,"https://huggingface.co/latincy/la_core_web_sm/resolve/main/la_core_web_sm-3.9.8-py3-none-any.whl",!1,1)
B.bK=new A.c7("words-de",15,"https://huggingface.co/spacy/de_core_news_sm/resolve/main/de_core_news_sm-any-py3-none-any.whl",!1,1)
B.bE=new A.c7("words-en",13,"https://huggingface.co/spacy/en_core_web_sm/resolve/main/en_core_web_sm-any-py3-none-any.whl",!1,1)
B.bF=new A.c7("words-fr",16,"https://huggingface.co/spacy/fr_core_news_sm/resolve/main/fr_core_news_sm-any-py3-none-any.whl",!1,1)
B.bM=new A.c7("words-he",185,"https://huggingface.co/dicta-il/dictabert-tiny-joint/resolve/main",!0,1)
B.e9=s([B.hP,B.hQ,B.i1,B.hW,B.i0,B.i_,B.hK,B.hZ,B.hM,B.hL,B.hV,B.hO,B.hY,B.hU,B.i2,B.hR,B.hX,B.hN,B.hS,B.hT,B.eO,B.eP,B.eN,B.bI,B.bH,B.bJ,B.bL,B.bG,B.bK,B.bE,B.bF,B.bM],A.ap("p<cL>"))
B.aZ=s(["","eol","space"],t.s)
B.ea=s([1732584193,4023233417,2562383102,271733878,3285377520],t.t)
B.fB=new A.m("(?<=.)[\u05d5\u05d9]","")
B.eb=s([B.fB],t.J)
B.W=s([0,1,3,7,15,31,63,127,255],t.t)
B.ec=s([16,17,18,0,8,7,9,6,10,5,11,4,12,3,13,2,14,1,15],t.t)
B.ed=s([4,3,2,2,2,2,2,2,2,2,2,2,2,1,1,1,2,2,2,2,2,2,2,2,2,3,2,1,1,1,1,1,-1,-1,-1,-1],t.t)
B.b7=new A.bE(0,"shift")
B.b8=new A.bE(1,"reduce")
B.b9=new A.bE(2,"left")
B.ba=new A.bE(3,"right")
B.bb=new A.bE(4,"stop")
B.af=s([B.b7,B.b8,B.b9,B.ba,B.bb],A.ap("p<bE>"))
B.ee=s([1,4,3,2,2,2,2,2,2,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,-1,-1,-1,-1,-1,-1,-1],t.t)
B.F=s([1667474886,2088535288,2004326894,2071694838,4075949567,1802223062,1869591006,3318043793,808472672,16843522,1734846926,724270422,4278065639,3621216949,2880169549,1987484396,3402253711,2189597983,3385409673,2105378810,4210693615,1499065266,1195886990,4042263547,2913856577,3570689971,2728590687,2947541573,2627518243,2762274643,1920112356,3233831835,3082273397,4261223649,2475929149,640051788,909531756,1061110142,4160160501,3435941763,875846760,2779116625,3857003729,4059105529,1903268834,3638064043,825316194,353713962,67374088,3351728789,589522246,3284360861,404236336,2526454071,84217610,2593830191,117901582,303183396,2155911963,3806477791,3958056653,656894286,2998062463,1970642922,151591698,2206440989,741110872,437923380,454765878,1852748508,1515908788,2694904667,1381168804,993742198,3604373943,3014905469,690584402,3823320797,791638366,2223281939,1398011302,3520161977,0,3991743681,538992704,4244381667,2981218425,1532751286,1785380564,3419096717,3200178535,960056178,1246420628,1280103576,1482221744,3486468741,3503319995,4025428677,2863326543,4227536621,1128514950,1296947098,859002214,2240123921,1162203018,4193849577,33687044,2139062782,1347481760,1010582648,2678045221,2829640523,1364325282,2745433693,1077985408,2408548869,2459086143,2644360225,943212656,4126475505,3166494563,3065430391,3671750063,555836226,269496352,4294908645,4092792573,3537006015,3452783745,202118168,320025894,3974901699,1600119230,2543297077,1145359496,387397934,3301201811,2812801621,2122220284,1027426170,1684319432,1566435258,421079858,1936954854,1616945344,2172753945,1330631070,3705438115,572679748,707427924,2425400123,2290647819,1179044492,4008585671,3099120491,336870440,3739122087,1583276732,185277718,3688593069,3772791771,842159716,976899700,168435220,1229577106,101059084,606366792,1549591736,3267517855,3553849021,2897014595,1650632388,2442242105,2509612081,3840161747,2038008818,3890688725,3368567691,926374254,1835907034,2374863873,3587531953,1313788572,2846482505,1819063512,1448540844,4109633523,3941213647,1701162954,2054852340,2930698567,134748176,3132806511,2021165296,623210314,774795868,471606328,2795958615,3031746419,3334885783,3907527627,3722280097,1953799400,522133822,1263263126,3183336545,2341176845,2324333839,1886425312,1044267644,3048588401,1718004428,1212733584,50529542,4143317495,235803164,1633788866,892690282,1465383342,3115962473,2256965911,3250673817,488449850,2661202215,3789633753,4177007595,2560144171,286339874,1768537042,3654906025,2391705863,2492770099,2610673197,505291324,2273808917,3924369609,3469625735,1431699370,673740880,3755965093,2358021891,2711746649,2307489801,218961690,3217021541,3873845719,1111672452,1751693520,1094828930,2576986153,757954394,252645662,2964376443,1414855848,3149649517,370555436],t.t)
B.b_=s([3,4,5,6,7,8,9,10,11,13,15,17,19,23,27,31,35,43,51,59,67,83,99,115,131,163,195,227,258],t.t)
B.ef=s(["Semantic domains come with the UBS Dictionary of the Greek New Testament."],t.s)
B.eg=s([1,2,3,4,5,7,9,13,17,25,33,49,65,97,129,193,257,385,513,769,1025,1537,2049,3073,4097,6145,8193,12289,16385,24577],t.t)
B.b0=s(["noun","verb","adj","adp","adv","aux","cconj","det","pron","punct","sconj","propn","num","part","intj","sym","x","conj"],t.s)
B.eh=s([0,2,4,8,12,20,28,44,60,92],t.t)
B.ei=s([8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,7,7,7,7,7,7,7,7,7,7,7,7,7,7,7,7,7,7,7,7,7,7,7,7,8,8,8,8,8,8,8,8],t.t)
B.b1=s([0,0,0,0,0,0,0,0,1,1,1,1,2,2,2,2,3,3,3,3,4,4,4,4,5,5,5,5,0,0,0],t.t)
B.ek=s([49,65,89,38,83,89],t.t)
B.dT=s(["\u05dc\u05db\u05e9","\u05db\u05e9","\u05de\u05e9","\u05d1\u05e9","\u05dc\u05e9"],t.s)
B.dC=s(["\u05de"],t.s)
B.dn=s(["\u05e9"],t.s)
B.dQ=s(["\u05d4"],t.s)
B.e7=s(["\u05d5"],t.s)
B.d5=s(["\u05db"],t.s)
B.ej=s(["\u05dc"],t.s)
B.dB=s(["\u05d1"],t.s)
B.el=s([B.dT,B.dC,B.dn,B.dQ,B.e7,B.d5,B.ej,B.dB],t.tZ)
B.f1={"\u05e9":0,"\u05de\u05e9":1,"\u05db\u05e9":2,"\u05dc\u05db\u05e9":3,"\u05d1\u05e9":4,"\u05dc\u05e9":5,"\u05d5":6,"\u05dc":7,"\u05d4":8,"\u05de":9,"\u05d1":10,"\u05db":11}
B.K=s(["SCONJ"],t.s)
B.dw=s(["CCONJ"],t.s)
B.aR=s(["ADP"],t.s)
B.dz=s(["DET","SCONJ"],t.s)
B.du=s(["ADP","SCONJ"],t.s)
B.dt=s(["ADP","ADV"],t.s)
B.em=new A.a8(B.f1,[B.K,B.K,B.K,B.K,B.K,B.K,B.dw,B.aR,B.dz,B.du,B.aR,B.dt],A.ap("a8<c,h<c>>"))
B.b2=new A.b8([1569,"\u02be",1571,"\u02be",1572,"\u02be",1573,"\u02be",1574,"\u02be",1576,"b",1662,"p",1578,"t",1579,"\u1e6f",1580,"\u01e7",1670,"\u010d",1581,"\u1e25",1582,"\u1e2b",1583,"d",1584,"\u1e0f",1585,"r",1586,"z",1688,"\u017e",1587,"s",1588,"\u0161",1589,"\u1e63",1590,"\u1e0d",1591,"\u1e6d",1592,"\u1e93",1593,"\u02bf",1594,"\u0121",1601,"f",1602,"q",1603,"k",1705,"k",1711,"g",1604,"l",1605,"m",1606,"n",1607,"h",1608,"w",1610,"y",1740,"y",1577,"h"],t.sr)
B.fh={"embeddings.word_embeddings.weight":0,"embeddings.position_embeddings.weight":1,"embeddings.token_type_embeddings.weight":2,"embeddings.LayerNorm.weight":3,"embeddings.LayerNorm.bias":4}
B.en=new A.a8(B.fh,["token_embd.weight","position_embd.weight","token_types.weight","token_embd_norm.weight","token_embd_norm.bias"],t.w)
B.f9={"01.Genesis":0,"02.Exodus":1,"03.Leviticus":2,"04.Numeri":3,"05.Deuteronomium":4,"06.Josue":5,"08.Judices":6,"10.Ruth":7,"11.Regnorum_I":8,"12.Regnorum_II":9,"13.Regnorum_III":10,"14.Regnorum_IV":11,"15.Paralipomenon_I":12,"16.Paralipomenon_II":13,"17.Esdras_A":14,"18.Esdras_B":15,"19.Esther":16,"20.Judith":17,"21.Tobias":18,"23.Machabaeorum_i":19,"24.Machabaeorum_ii":20,"25.Machabaeorum_iii":21,"26.Machabaeorum_iv":22,"27.Psalmi":23,"28.Odae":24,"29.Proverbia":25,"31.Canticum":26,"32.Job":27,"33.Sapientia_Salomonis":28,"34.Ecclesiasticus":29,"35.Psalmi_Salomonis":30,"36.Osee":31,"37.Amos":32,"38.Michaeas":33,"39.Joel":34,"40.Abdias":35,"41.Jonas":36,"42.Nahum":37,"43.Habacuc":38,"44.Sophonias":39,"45.Aggaeus":40,"46.Zacharias":41,"47.Malachias":42,"48.Isaias":43,"49.Jeremias":44,"50.Baruch":45,"51.Threni_seu_Lamentationes":46,"52.Epistula_Jeremiae":47,"53.Ezechiel":48,"54.Susanna_translatio_Graeca":49,"55.Susanna_Theodotionis_versio":50,"56.Daniel_translatio_Graeca":51,"57.Daniel_Theodotionis_versio":52,"58.Bel_et_Draco_translatio_Graeca":53,"59.Bel_et_Draco_Theodotionis_versio":54}
B.ag=new A.a8(B.f9,["Gen","Exod","Lev","Num","Deut","Josh","Judg","Ruth","1Kgdms","2Kgdms","3Kgdms","4Kgdms","1Chr","2Chr","1Esd","2Esd","Esth","Jdt","Tob","1Macc","2Macc","3Macc","4Macc","Ps","Odes","Prov","Song","Job","Wis","Sir","PssSol","Hos","Amos","Mic","Joel","Obad","Jonah","Nah","Hab","Zeph","Hag","Zech","Mal","Isa","Jer","Bar","Lam","EpJer","Ezek","Sus","SusTh","Dan","DanTh","Bel","BelTh"],t.w)
B.f7={"attention.self.query":0,"attention.self.key":1,"attention.self.value":2,"attention.output.dense":3,"attention.output.LayerNorm":4,"intermediate.dense":5,"output.dense":6,"output.LayerNorm":7}
B.eo=new A.a8(B.f7,["attn_q","attn_k","attn_v","attn_output","attn_output_norm","ffn_up","ffn_down","layer_output_norm"],t.w)
B.eY={"N-":0,NP:1,"V-":2,RA:3,"C-":4,"P-":5,"A-":6,"D-":7,"X-":8,"I-":9,RP:10,RR:11,RD:12,RI:13}
B.eq=new A.a8(B.eY,["noun","noun","verb","det","conj","prep","adj","adv","ptcl","intj","pron","pron","pron","pron"],t.w)
B.ft={greek:0,hebrew:1,arabic:2,latin:3,german:4,other:5}
B.dq=s([963],t.t)
B.eL=new A.b8([962,B.dq],t.e)
B.da=s([1499],t.t)
B.db=s([1502],t.t)
B.dc=s([1504],t.t)
B.dd=s([1508],t.t)
B.de=s([1510],t.t)
B.eu=new A.b8([1498,B.da,1501,B.db,1503,B.dc,1507,B.dd,1509,B.de],t.e)
B.df=s([1575],t.t)
B.aD=s([1610],t.t)
B.dg=s([1603],t.t)
B.U=s([1607],t.t)
B.aG=s([48],t.t)
B.aH=s([49],t.t)
B.aI=s([50],t.t)
B.aJ=s([51],t.t)
B.aK=s([52],t.t)
B.aL=s([53],t.t)
B.aM=s([54],t.t)
B.aN=s([55],t.t)
B.aO=s([56],t.t)
B.aP=s([57],t.t)
B.eH=new A.b8([1649,B.df,1609,B.aD,1740,B.aD,1705,B.dg,1577,B.U,1749,B.U,1729,B.U,1726,B.U,1776,B.aG,1777,B.aH,1778,B.aI,1779,B.aJ,1780,B.aK,1781,B.aL,1782,B.aM,1783,B.aN,1784,B.aO,1785,B.aP,1632,B.aG,1633,B.aH,1634,B.aI,1635,B.aJ,1636,B.aK,1637,B.aL,1638,B.aM,1639,B.aN,1640,B.aO,1641,B.aP],t.e)
B.d4=s([105],t.t)
B.d8=s([117],t.t)
B.dr=s([97,101],t.t)
B.d6=s([111,101],t.t)
B.ab=s([115],t.t)
B.ev=new A.b8([106,B.d4,118,B.d8,230,B.dr,339,B.d6,383,B.ab],t.e)
B.d7=s([115,115],t.t)
B.ew=new A.b8([383,B.ab,223,B.d7],t.e)
B.et=new A.b8([383,B.ab],t.e)
B.er=new A.a8(B.ft,[B.eL,B.eu,B.eH,B.ev,B.ew,B.et],A.ap("a8<c,D<b,h<b>>>"))
B.es=new A.b8([8,"\\b",9,"\\t",10,"\\n",11,"\\v",12,"\\f",13,"\\r",34,'\\"',39,"\\'",92,"\\\\"],t.sr)
B.f3={amp:0,lt:1,gt:2,quot:3,apos:4,"#39":5,nbsp:6}
B.ex=new A.a8(B.f3,["&","<",">",'"',"'","'","\xa0"],t.w)
B.fr={eng:0,lxx:1,vul:2}
B.ey=new A.a8(B.fr,["GEN 31 55 1 GEN 32 1;GEN 32 1 32 GEN 32 2;EXO 8 1 4 EXO 7 26;EXO 8 5 28 EXO 8 1;EXO 22 1 1 EXO 21 37;EXO 22 2 30 EXO 22 1;LEV 6 1 7 LEV 5 20;LEV 6 8 23 LEV 6 1;NUM 16 36 15 NUM 17 1;NUM 17 1 13 NUM 17 16;NUM 29 40 1 NUM 30 1;NUM 30 1 16 NUM 30 2;DEU 12 32 1 DEU 13 1;DEU 13 1 18 DEU 13 2;DEU 22 30 1 DEU 23 1;DEU 23 1 25 DEU 23 2;DEU 29 1 1 DEU 28 69;DEU 29 2 28 DEU 29 1;1SA 20 42 1 1SA 21 1;1SA 21 1 15 1SA 21 2;1SA 23 29 1 1SA 24 1;1SA 24 1 22 1SA 24 2;2SA 18 33 1 2SA 19 1;2SA 19 1 43 2SA 19 2;1KI 4 21 14 1KI 5 1;1KI 5 1 18 1KI 5 15;1KI 22 43 11 1KI 22 44;2KI 11 21 1 2KI 12 1;2KI 12 1 21 2KI 12 2;1CH 6 1 15 1CH 5 27;1CH 6 16 66 1CH 6 1;1CH 12 4 37 1CH 12 5;2CH 2 1 1 2CH 1 18;2CH 2 2 17 2CH 2 1;2CH 14 1 1 2CH 13 23;2CH 14 2 14 2CH 14 1;NEH 4 1 6 NEH 3 33;NEH 4 7 17 NEH 4 1;NEH 7 69 5 NEH 7 68;NEH 9 38 1 NEH 10 1;NEH 10 1 39 NEH 10 2;JOB 41 1 8 JOB 40 25;JOB 41 9 26 JOB 41 1;PSA 3 0 9 PSA 3 1;PSA 4 0 9 PSA 4 1;PSA 5 0 13 PSA 5 1;PSA 6 0 11 PSA 6 1;PSA 7 0 18 PSA 7 1;PSA 8 0 10 PSA 8 1;PSA 9 0 21 PSA 9 1;PSA 12 0 9 PSA 12 1;PSA 13 0 6 PSA 13 1;PSA 18 0 51 PSA 18 1;PSA 19 0 15 PSA 19 1;PSA 20 0 10 PSA 20 1;PSA 21 0 14 PSA 21 1;PSA 22 0 32 PSA 22 1;PSA 30 0 13 PSA 30 1;PSA 31 0 25 PSA 31 1;PSA 34 0 23 PSA 34 1;PSA 36 0 13 PSA 36 1;PSA 38 0 23 PSA 38 1;PSA 39 0 14 PSA 39 1;PSA 40 0 18 PSA 40 1;PSA 41 0 14 PSA 41 1;PSA 42 0 12 PSA 42 1;PSA 44 0 27 PSA 44 1;PSA 45 0 18 PSA 45 1;PSA 46 0 12 PSA 46 1;PSA 47 0 10 PSA 47 1;PSA 48 0 15 PSA 48 1;PSA 49 0 21 PSA 49 1;PSA 51 0 1 PSA 51 1;PSA 51 0 1 PSA 51 2;PSA 51 1 19 PSA 51 3;PSA 52 0 1 PSA 52 1;PSA 52 0 1 PSA 52 2;PSA 52 1 9 PSA 52 3;PSA 53 0 7 PSA 53 1;PSA 54 0 1 PSA 54 1;PSA 54 0 1 PSA 54 2;PSA 54 1 7 PSA 54 3;PSA 55 0 24 PSA 55 1;PSA 56 0 14 PSA 56 1;PSA 57 0 12 PSA 57 1;PSA 58 0 12 PSA 58 1;PSA 59 0 18 PSA 59 1;PSA 60 0 1 PSA 60 1;PSA 60 0 1 PSA 60 2;PSA 60 1 12 PSA 60 3;PSA 61 0 9 PSA 61 1;PSA 62 0 13 PSA 62 1;PSA 63 0 12 PSA 63 1;PSA 64 0 11 PSA 64 1;PSA 65 0 14 PSA 65 1;PSA 67 0 8 PSA 67 1;PSA 68 0 36 PSA 68 1;PSA 69 0 37 PSA 69 1;PSA 70 0 6 PSA 70 1;PSA 75 0 11 PSA 75 1;PSA 76 0 13 PSA 76 1;PSA 77 0 21 PSA 77 1;PSA 80 0 20 PSA 80 1;PSA 81 0 17 PSA 81 1;PSA 83 0 19 PSA 83 1;PSA 84 0 13 PSA 84 1;PSA 85 0 14 PSA 85 1;PSA 88 0 19 PSA 88 1;PSA 89 0 53 PSA 89 1;PSA 92 0 16 PSA 92 1;PSA 102 0 29 PSA 102 1;PSA 108 0 14 PSA 108 1;PSA 140 0 14 PSA 140 1;PSA 142 0 8 PSA 142 1;ECC 5 1 1 ECC 4 17;ECC 5 2 19 ECC 5 1;SNG 6 13 1 SNG 7 1;SNG 7 1 13 SNG 7 2;ISA 9 1 1 ISA 8 23;ISA 9 2 20 ISA 9 1;ISA 64 2 11 ISA 64 1;JER 9 1 1 JER 8 23;JER 9 2 25 JER 9 1;EZK 20 45 2 EZK 21 1;EZK 20 47 1 EZK 21 3;EZK 20 48 2 EZK 21 4;EZK 21 1 32 EZK 21 6;DAN 4 1 3 DAN 3 31;DAN 4 4 34 DAN 4 1;DAN 5 31 1 DAN 6 1;DAN 6 1 28 DAN 6 2;HOS 1 10 2 HOS 2 1;HOS 2 1 23 HOS 2 3;HOS 11 12 1 HOS 12 1;HOS 12 1 14 HOS 12 2;HOS 13 16 1 HOS 14 1;HOS 14 1 9 HOS 14 2;JOL 2 28 5 JOL 3 1;JOL 3 1 21 JOL 4 1;JON 1 17 1 JON 2 1;JON 2 1 10 JON 2 2;MIC 5 1 1 MIC 4 14;MIC 5 2 14 MIC 5 1;NAM 1 15 1 NAM 2 1;NAM 2 1 13 NAM 2 2;ZEC 1 18 4 ZEC 2 1;ZEC 2 1 13 ZEC 2 5;MAL 4 1 6 MAL 3 19;BAR 6 1 73 LJE 1 1;DAG 13 1 63 SUS 1 1;DAG 14 1 42 BEL 1 1;ESG 1 19 21 ESG 1 2;ESG 3 21 1 ESG 3 14;ESG 3 22 1 ESG 3 15;ESG 5 11 1 ESG 5 2;ESG 5 12 1 ESG 5 2;ESG 5 17 12 ESG 5 3;ESG 8 37 5 ESG 8 13;S3Y 1 1 29 DAG 3 24;S3Y 1 30 2 DAG 3 52;S3Y 1 33 1 DAG 3 54;S3Y 1 32 1 DAG 3 55;S3Y 1 34 2 DAG 3 56;S3Y 1 37 1 DAG 3 58;S3Y 1 36 1 DAG 3 59;S3Y 1 38 31 DAG 3 60","DAG 1 1 21 DAN 1 1;DAG 2 1 49 DAN 2 1;DAG 3 1 23 DAN 3 1;DAG 3 91 7 DAN 3 24;DAG 4 1 3 DAN 3 31;DAG 4 4 34 DAN 4 1;DAG 4 1 2 DAN 4 4;DAG 5 1 30 DAN 5 1;DAG 6 1 29 DAN 6 1;DAG 7 1 28 DAN 7 1;DAG 8 1 27 DAN 8 1;DAG 9 1 27 DAN 9 1;DAG 10 1 21 DAN 10 1;DAG 11 1 45 DAN 11 1;DAG 12 1 13 DAN 12 1;EXO 20 13 1 EXO 20 14;EXO 20 14 1 EXO 20 15;EXO 20 15 1 EXO 20 13;EXO 21 16 1 EXO 21 17;EXO 21 17 1 EXO 21 16;EXO 36 9 1 EXO 39 2;EXO 36 10 1 EXO 39 3;EXO 36 11 1 EXO 39 4;EXO 36 12 1 EXO 39 5;EXO 36 13 1 EXO 39 6;EXO 36 14 1 EXO 39 7;EXO 36 15 1 EXO 39 8;EXO 36 16 1 EXO 39 9;EXO 36 17 1 EXO 39 10;EXO 36 20 1 EXO 39 13;EXO 36 21 1 EXO 39 14;EXO 36 22 1 EXO 39 15;EXO 36 23 1 EXO 39 16;EXO 36 25 1 EXO 39 17;EXO 36 26 1 EXO 39 18;EXO 36 27 1 EXO 39 19;EXO 36 28 1 EXO 39 20;EXO 36 29 1 EXO 39 21;EXO 36 30 1 EXO 39 22;EXO 36 31 1 EXO 39 23;EXO 36 32 1 EXO 39 24;EXO 36 33 1 EXO 39 25;EXO 36 34 1 EXO 39 26;EXO 36 35 1 EXO 39 27;EXO 36 36 1 EXO 39 28;EXO 36 37 1 EXO 39 29;EXO 36 38 1 EXO 39 30;DEU 5 17 1 DEU 5 18;DEU 5 18 1 DEU 5 17;ESG 1 1 22 EST 1 1;ESG 2 1 23 EST 2 1;ESG 3 1 15 EST 3 1;ESG 4 1 17 EST 4 1;ESG 5 1 14 EST 5 1;ESG 6 1 14 EST 6 1;ESG 7 1 10 EST 7 1;ESG 8 1 17 EST 8 1;ESG 9 1 32 EST 9 1;ESG 10 1 3 EST 10 1;PSA 9 22 1 PSA 10 0;PSA 9 22 18 PSA 10 1;PSA 10 0 8 PSA 11 0;PSA 11 0 10 PSA 12 0;PSA 12 0 7 PSA 13 0;PSA 13 0 8 PSA 14 0;PSA 14 0 6 PSA 15 0;PSA 15 0 12 PSA 16 0;PSA 16 0 16 PSA 17 0;PSA 17 0 52 PSA 18 0;PSA 18 0 16 PSA 19 0;PSA 19 0 11 PSA 20 0;PSA 20 0 15 PSA 21 0;PSA 21 0 33 PSA 22 0;PSA 22 0 7 PSA 23 0;PSA 23 0 11 PSA 24 0;PSA 24 0 23 PSA 25 0;PSA 25 0 13 PSA 26 0;PSA 26 0 15 PSA 27 0;PSA 27 0 10 PSA 28 0;PSA 28 0 12 PSA 29 0;PSA 29 0 14 PSA 30 0;PSA 30 0 26 PSA 31 0;PSA 31 0 12 PSA 32 0;PSA 32 0 23 PSA 33 0;PSA 33 0 24 PSA 34 0;PSA 34 0 29 PSA 35 0;PSA 35 0 14 PSA 36 0;PSA 36 0 41 PSA 37 0;PSA 37 0 24 PSA 38 0;PSA 38 0 15 PSA 39 0;PSA 39 0 19 PSA 40 0;PSA 40 0 15 PSA 41 0;PSA 41 0 13 PSA 42 0;PSA 42 0 6 PSA 43 0;PSA 43 0 28 PSA 44 0;PSA 44 0 19 PSA 45 0;PSA 45 0 13 PSA 46 0;PSA 46 0 11 PSA 47 0;PSA 47 0 16 PSA 48 0;PSA 48 0 22 PSA 49 0;PSA 49 0 24 PSA 50 0;PSA 50 0 22 PSA 51 0;PSA 51 0 12 PSA 52 0;PSA 52 0 8 PSA 53 0;PSA 53 0 10 PSA 54 0;PSA 54 0 25 PSA 55 0;PSA 55 0 15 PSA 56 0;PSA 56 0 13 PSA 57 0;PSA 57 0 13 PSA 58 0;PSA 58 0 19 PSA 59 0;PSA 59 0 15 PSA 60 0;PSA 60 0 10 PSA 61 0;PSA 61 0 14 PSA 62 0;PSA 62 0 13 PSA 63 0;PSA 63 0 12 PSA 64 0;PSA 64 0 15 PSA 65 0;PSA 65 0 21 PSA 66 0;PSA 66 0 9 PSA 67 0;PSA 67 0 37 PSA 68 0;PSA 68 0 38 PSA 69 0;PSA 69 0 7 PSA 70 0;PSA 70 0 25 PSA 71 0;PSA 71 0 21 PSA 72 0;PSA 72 0 29 PSA 73 0;PSA 73 0 24 PSA 74 0;PSA 74 0 12 PSA 75 0;PSA 75 0 14 PSA 76 0;PSA 76 0 22 PSA 77 0;PSA 77 0 73 PSA 78 0;PSA 78 0 14 PSA 79 0;PSA 79 0 21 PSA 80 0;PSA 80 0 18 PSA 81 0;PSA 81 0 9 PSA 82 0;PSA 82 0 20 PSA 83 0;PSA 83 0 14 PSA 84 0;PSA 84 0 15 PSA 85 0;PSA 85 0 18 PSA 86 0;PSA 86 0 8 PSA 87 0;PSA 87 0 20 PSA 88 0;PSA 88 0 54 PSA 89 0;PSA 89 0 18 PSA 90 0;PSA 90 0 17 PSA 91 0;PSA 91 0 17 PSA 92 0;PSA 92 0 6 PSA 93 0;PSA 93 0 24 PSA 94 0;PSA 94 0 12 PSA 95 0;PSA 95 0 14 PSA 96 0;PSA 96 0 13 PSA 97 0;PSA 97 0 10 PSA 98 0;PSA 98 0 10 PSA 99 0;PSA 99 0 6 PSA 100 0;PSA 100 0 9 PSA 101 0;PSA 101 0 30 PSA 102 0;PSA 102 0 23 PSA 103 0;PSA 103 0 36 PSA 104 0;PSA 104 0 46 PSA 105 0;PSA 105 0 49 PSA 106 0;PSA 106 0 44 PSA 107 0;PSA 107 0 15 PSA 108 0;PSA 108 0 32 PSA 109 0;PSA 109 0 8 PSA 110 0;PSA 110 0 11 PSA 111 0;PSA 111 0 11 PSA 112 0;PSA 112 0 10 PSA 113 0;PSA 113 0 9 PSA 114 0;PSA 113 9 1 PSA 115 0;PSA 113 9 18 PSA 115 1;PSA 114 0 10 PSA 116 0;PSA 115 0 1 PSA 116 10;PSA 115 1 10 PSA 116 10;PSA 116 0 3 PSA 117 0;PSA 117 0 30 PSA 118 0;PSA 118 0 177 PSA 119 0;PSA 119 0 8 PSA 120 0;PSA 120 0 9 PSA 121 0;PSA 121 0 10 PSA 122 0;PSA 122 0 5 PSA 123 0;PSA 123 0 9 PSA 124 0;PSA 124 0 6 PSA 125 0;PSA 125 0 7 PSA 126 0;PSA 126 0 6 PSA 127 0;PSA 127 0 7 PSA 128 0;PSA 128 0 9 PSA 129 0;PSA 129 0 9 PSA 130 0;PSA 130 0 4 PSA 131 0;PSA 131 0 19 PSA 132 0;PSA 132 0 4 PSA 133 0;PSA 133 0 4 PSA 134 0;PSA 134 0 22 PSA 135 0;PSA 135 0 27 PSA 136 0;PSA 136 0 10 PSA 137 0;PSA 137 0 9 PSA 138 0;PSA 138 0 25 PSA 139 0;PSA 139 0 15 PSA 140 0;PSA 140 0 11 PSA 141 0;PSA 141 0 9 PSA 142 0;PSA 142 0 13 PSA 143 0;PSA 143 0 16 PSA 144 0;PSA 144 0 22 PSA 145 0;PSA 145 0 11 PSA 146 0;PSA 146 0 12 PSA 147 0;PSA 147 0 1 PSA 147 12;PSA 147 1 9 PSA 147 12;PSA 151 0 8 PS2 1 0;JER 25 14 6 JER 49 34;JER 25 20 1 JER 49 34;JER 26 1 28 JER 46 1;JER 27 1 46 JER 50 1;JER 28 1 64 JER 51 1;JER 29 1 7 JER 47 1;JER 30 1 16 JER 49 7;JER 30 17 6 JER 49 1;JER 30 23 6 JER 49 28;JER 30 29 5 JER 49 23;JER 31 1 44 JER 48 1;JER 32 13 1 JER 25 13;JER 32 15 24 JER 25 15;JER 33 1 24 JER 26 1;JER 34 1 22 JER 27 1;JER 35 1 17 JER 28 1;JER 36 1 32 JER 29 1;JER 37 1 24 JER 30 1;JER 38 1 40 JER 31 1;JER 39 1 44 JER 32 1;JER 40 1 13 JER 33 1;JER 41 1 22 JER 34 1;JER 42 1 19 JER 35 1;JER 43 1 32 JER 36 1;JER 44 1 21 JER 37 1;JER 45 1 28 JER 38 1;JER 46 1 3 JER 39 1;JER 46 14 5 JER 39 14;JER 47 1 16 JER 40 1;JER 48 1 18 JER 41 1;JER 49 1 22 JER 42 1;JER 50 1 13 JER 43 1;JER 51 1 30 JER 44 1;JER 51 31 5 JER 45 1;DAG 1 1 21 DAN 1 1;DAG 2 1 49 DAN 2 1;DAG 3 1 23 DAN 3 1;DAG 3 91 7 DAN 3 24;DAG 4 1 3 DAN 3 31;DAG 4 4 34 DAN 4 1;DAG 5 1 31 DAN 5 1;DAG 6 1 28 DAN 6 1;DAG 7 1 28 DAN 7 1;DAG 8 1 27 DAN 8 1;DAG 9 1 27 DAN 9 1;DAG 10 1 21 DAN 10 1;DAG 11 1 45 DAN 11 1;DAG 12 1 13 DAN 12 1;EZR 11 1 11 NEH 1 1;EZR 12 1 20 NEH 2 1;EZR 13 1 38 NEH 3 1;EZR 14 1 17 NEH 4 1;EZR 15 1 19 NEH 5 1;EZR 16 1 19 NEH 6 1;EZR 17 1 72 NEH 7 1;EZR 18 1 18 NEH 8 1;EZR 19 1 37 NEH 9 1;EZR 20 1 40 NEH 10 1;EZR 21 1 36 NEH 11 1;EZR 22 1 47 NEH 12 1;EZR 23 1 31 NEH 13 1;2ES 3 1 36 EZA 1 1;2ES 4 1 52 EZA 2 1;2ES 5 1 56 EZA 3 1;2ES 6 1 59 EZA 4 1;2ES 7 1 35 EZA 5 1;2ES 7 106 35 EZA 5 36;2ES 8 1 63 EZA 6 1;2ES 9 1 47 EZA 7 1;2ES 10 1 60 EZA 8 1;2ES 11 1 46 EZA 9 1;2ES 12 1 51 EZA 10 1;2ES 13 1 58 EZA 11 1;2ES 14 1 48 EZA 12 1","GEN 31 55 1 GEN 32 1;GEN 32 1 32 GEN 32 2;GEN 49 31 1 GEN 49 31;GEN 49 31 1 GEN 49 32;GEN 49 32 1 GEN 49 33;GEN 50 22 1 GEN 50 22;GEN 50 22 1 GEN 50 23;GEN 50 23 3 GEN 50 24;EXO 8 1 4 EXO 7 26;EXO 8 5 28 EXO 8 1;EXO 22 1 1 EXO 21 37;EXO 22 2 30 EXO 22 1;EXO 40 13 1 EXO 40 13;EXO 40 13 1 EXO 40 14;EXO 40 13 1 EXO 40 15;EXO 40 14 23 EXO 40 16;LEV 6 1 7 LEV 5 20;LEV 6 8 23 LEV 6 1;LEV 26 45 1 LEV 26 45;LEV 26 45 1 LEV 26 46;NUM 11 34 1 NUM 11 34;NUM 11 34 1 NUM 11 35;NUM 13 1 1 NUM 12 16;NUM 13 2 33 NUM 13 1;NUM 16 36 15 NUM 17 1;NUM 17 1 13 NUM 17 16;NUM 20 28 1 NUM 20 28;NUM 20 29 1 NUM 20 28;NUM 20 30 1 NUM 20 29;NUM 26 1 1 NUM 25 19;NUM 26 1 1 NUM 26 1;DEU 12 32 1 DEU 13 1;DEU 13 1 18 DEU 13 2;DEU 22 30 1 DEU 23 1;DEU 23 1 25 DEU 23 2;DEU 29 1 1 DEU 28 69;DEU 29 2 28 DEU 29 1;JOS 4 23 1 JOS 4 23;JOS 4 24 1 JOS 4 23;JOS 4 25 1 JOS 4 24;JOS 5 14 1 JOS 5 14;JOS 5 15 1 JOS 5 14;JOS 5 16 1 JOS 5 15;JOS 21 36 1 JOS 21 36;JOS 21 36 1 JOS 21 37;JOS 21 37 1 JOS 21 38;JOS 21 37 1 JOS 21 39;JOS 21 38 6 JOS 21 40;JDG 5 31 1 JDG 5 31;JDG 5 32 1 JDG 5 31;JDG 21 24 1 JDG 21 24;JDG 21 24 1 JDG 21 25;1SA 20 43 1 1SA 21 1;1SA 21 1 15 1SA 21 2;2SA 18 33 1 2SA 19 1;2SA 19 1 43 2SA 19 2;1KI 4 21 14 1KI 5 1;1KI 5 1 18 1KI 5 15;2KI 11 21 1 2KI 12 1;2KI 12 1 21 2KI 12 2;1CH 6 1 15 1CH 5 27;1CH 6 16 66 1CH 6 1;1CH 11 46 1 1CH 11 46;1CH 11 46 1 1CH 11 47;1CH 12 4 1 1CH 12 4;1CH 12 4 1 1CH 12 5;1CH 12 5 36 1CH 12 6;1CH 20 7 1 1CH 20 7;1CH 20 7 1 1CH 20 8;2CH 2 1 1 2CH 1 18;2CH 2 2 17 2CH 2 1;2CH 14 1 1 2CH 13 23;2CH 14 2 14 2CH 14 1;NEH 3 30 1 NEH 3 30;NEH 3 30 1 NEH 3 31;NEH 3 31 1 NEH 3 32;NEH 4 1 6 NEH 3 33;NEH 4 7 17 NEH 4 1;NEH 7 67 1 NEH 7 67;NEH 7 68 1 NEH 7 67;NEH 7 69 5 NEH 7 68;NEH 9 38 1 NEH 10 1;NEH 10 1 39 NEH 10 2;NEH 12 33 1 NEH 12 33;NEH 12 33 1 NEH 12 34;NEH 12 34 13 NEH 12 35;JOB 16 4 1 JOB 16 4;JOB 16 5 1 JOB 16 4;JOB 16 6 18 JOB 16 5;JOB 39 31 5 JOB 40 1;JOB 40 1 27 JOB 40 6;JOB 40 28 1 JOB 41 1;JOB 41 1 25 JOB 41 2;JOB 42 16 1 JOB 42 16;JOB 42 16 1 JOB 42 17;PSA 1 0 7 PSA 1 0;PSA 2 0 12 PSA 2 0;PSA 2 12 1 PSA 2 12;PSA 2 13 1 PSA 2 12;PSA 3 0 10 PSA 3 0;PSA 4 0 9 PSA 4 0;PSA 4 9 1 PSA 4 9;PSA 4 10 1 PSA 4 9;PSA 5 0 14 PSA 5 0;PSA 6 0 12 PSA 6 0;PSA 7 0 19 PSA 7 0;PSA 8 0 11 PSA 8 0;PSA 9 0 22 PSA 9 0;PSA 9 22 1 PSA 10 0;PSA 9 22 18 PSA 10 1;PSA 10 0 2 PSA 11 0;PSA 10 2 1 PSA 11 1;PSA 10 3 6 PSA 11 2;PSA 11 0 10 PSA 12 0;PSA 12 0 2 PSA 13 0;PSA 12 1 1 PSA 13 2;PSA 12 2 1 PSA 13 3;PSA 12 3 1 PSA 13 3;PSA 12 4 3 PSA 13 4;PSA 13 0 8 PSA 14 0;PSA 14 0 2 PSA 15 0;PSA 14 2 1 PSA 15 2;PSA 14 3 1 PSA 15 2;PSA 14 3 1 PSA 15 3;PSA 14 4 2 PSA 15 4;PSA 15 0 10 PSA 16 0;PSA 15 10 1 PSA 16 10;PSA 15 10 1 PSA 16 11;PSA 16 0 16 PSA 17 0;PSA 17 0 52 PSA 18 0;PSA 18 0 16 PSA 19 0;PSA 19 0 11 PSA 20 0;PSA 20 0 15 PSA 21 0;PSA 21 0 33 PSA 22 0;PSA 22 0 7 PSA 23 0;PSA 23 0 11 PSA 24 0;PSA 24 0 23 PSA 25 0;PSA 25 0 13 PSA 26 0;PSA 26 0 15 PSA 27 0;PSA 27 0 10 PSA 28 0;PSA 28 0 12 PSA 29 0;PSA 29 0 14 PSA 30 0;PSA 30 0 26 PSA 31 0;PSA 31 0 12 PSA 32 0;PSA 32 0 23 PSA 33 0;PSA 33 0 24 PSA 34 0;PSA 34 0 29 PSA 35 0;PSA 35 0 14 PSA 36 0;PSA 36 0 41 PSA 37 0;PSA 37 0 24 PSA 38 0;PSA 38 0 15 PSA 39 0;PSA 39 0 19 PSA 40 0;PSA 40 0 15 PSA 41 0;PSA 41 0 13 PSA 42 0;PSA 42 0 6 PSA 43 0;PSA 43 0 22 PSA 44 0;PSA 43 22 1 PSA 44 22;PSA 43 22 1 PSA 44 23;PSA 43 23 4 PSA 44 24;PSA 44 0 19 PSA 45 0;PSA 45 0 13 PSA 46 0;PSA 46 0 11 PSA 47 0;PSA 47 0 16 PSA 48 0;PSA 48 0 22 PSA 49 0;PSA 49 0 24 PSA 50 0;PSA 50 0 22 PSA 51 0;PSA 51 0 12 PSA 52 0;PSA 52 0 8 PSA 53 0;PSA 53 0 10 PSA 54 0;PSA 54 0 25 PSA 55 0;PSA 55 0 11 PSA 56 0;PSA 55 11 1 PSA 56 11;PSA 55 11 1 PSA 56 12;PSA 55 12 2 PSA 56 13;PSA 56 0 13 PSA 57 0;PSA 57 0 13 PSA 58 0;PSA 58 0 19 PSA 59 0;PSA 59 0 15 PSA 60 0;PSA 60 0 10 PSA 61 0;PSA 61 0 14 PSA 62 0;PSA 62 0 13 PSA 63 0;PSA 63 0 12 PSA 64 0;PSA 64 0 15 PSA 65 0;PSA 65 0 21 PSA 66 0;PSA 66 0 9 PSA 67 0;PSA 67 0 37 PSA 68 0;PSA 68 0 38 PSA 69 0;PSA 69 0 7 PSA 70 0;PSA 70 0 25 PSA 71 0;PSA 71 0 21 PSA 72 0;PSA 72 0 29 PSA 73 0;PSA 73 0 24 PSA 74 0;PSA 74 0 12 PSA 75 0;PSA 75 0 14 PSA 76 0;PSA 76 0 22 PSA 77 0;PSA 77 0 73 PSA 78 0;PSA 78 0 14 PSA 79 0;PSA 79 0 21 PSA 80 0;PSA 80 0 18 PSA 81 0;PSA 81 0 9 PSA 82 0;PSA 82 0 20 PSA 83 0;PSA 83 0 14 PSA 84 0;PSA 84 0 15 PSA 85 0;PSA 85 0 18 PSA 86 0;PSA 86 0 8 PSA 87 0;PSA 87 0 20 PSA 88 0;PSA 88 0 54 PSA 89 0;PSA 89 0 18 PSA 90 0;PSA 90 0 17 PSA 91 0;PSA 91 0 17 PSA 92 0;PSA 92 0 6 PSA 93 0;PSA 93 0 24 PSA 94 0;PSA 94 0 12 PSA 95 0;PSA 95 0 14 PSA 96 0;PSA 96 0 13 PSA 97 0;PSA 97 0 10 PSA 98 0;PSA 98 0 10 PSA 99 0;PSA 99 0 6 PSA 100 0;PSA 100 0 9 PSA 101 0;PSA 101 0 30 PSA 102 0;PSA 102 0 23 PSA 103 0;PSA 103 0 36 PSA 104 0;PSA 104 0 46 PSA 105 0;PSA 105 0 49 PSA 106 0;PSA 106 0 44 PSA 107 0;PSA 107 0 15 PSA 108 0;PSA 108 0 32 PSA 109 0;PSA 109 0 8 PSA 110 0;PSA 110 0 11 PSA 111 0;PSA 111 0 11 PSA 112 0;PSA 112 0 10 PSA 113 0;PSA 113 0 9 PSA 114 0;PSA 113 9 1 PSA 115 0;PSA 113 9 18 PSA 115 1;PSA 114 1 9 PSA 116 1;PSA 115 10 10 PSA 116 10;PSA 116 0 3 PSA 117 0;PSA 117 0 30 PSA 118 0;PSA 118 0 177 PSA 119 0;PSA 119 0 8 PSA 120 0;PSA 120 0 9 PSA 121 0;PSA 121 0 10 PSA 122 0;PSA 122 0 5 PSA 123 0;PSA 123 0 9 PSA 124 0;PSA 124 0 6 PSA 125 0;PSA 125 0 7 PSA 126 0;PSA 126 0 6 PSA 127 0;PSA 127 0 7 PSA 128 0;PSA 128 0 9 PSA 129 0;PSA 129 0 9 PSA 130 0;PSA 130 0 4 PSA 131 0;PSA 131 0 19 PSA 132 0;PSA 132 0 4 PSA 133 0;PSA 133 0 4 PSA 134 0;PSA 134 0 22 PSA 135 0;PSA 135 0 27 PSA 136 0;PSA 136 0 10 PSA 137 0;PSA 137 0 9 PSA 138 0;PSA 138 0 25 PSA 139 0;PSA 139 0 15 PSA 140 0;PSA 140 0 11 PSA 141 0;PSA 141 0 9 PSA 142 0;PSA 142 0 13 PSA 143 0;PSA 143 0 16 PSA 144 0;PSA 144 0 22 PSA 145 0;PSA 145 0 2 PSA 146 0;PSA 145 2 1 PSA 146 1;PSA 145 2 1 PSA 146 2;PSA 145 3 8 PSA 146 3;PSA 146 0 12 PSA 147 0;PSA 147 12 9 PSA 147 12;PSA 148 0 15 PSA 148 0;PSA 149 0 10 PSA 149 0;PSA 150 0 7 PSA 150 0;ECC 7 1 1 ECC 6 12;ECC 7 2 29 ECC 7 1;SNG 1 1 1 SNG 1 1;SNG 1 1 16 SNG 1 2;SNG 5 17 1 SNG 6 1;SNG 6 1 11 SNG 6 2;SNG 6 12 1 SNG 7 1;SNG 7 1 1 SNG 7 1;SNG 7 1 1 SNG 7 2;SNG 7 2 12 SNG 7 3;ISA 8 22 1 ISA 8 22;ISA 8 22 1 ISA 8 23;ISA 9 1 1 ISA 8 23;ISA 9 2 20 ISA 9 1;ISA 9 20 1 ISA 9 19;ISA 9 20 1 ISA 9 20;ISA 9 21 1 ISA 9 20;ISA 63 19 1 ISA 63 19;ISA 64 1 1 ISA 63 19;ISA 64 2 11 ISA 64 1;JER 9 1 1 JER 8 23;JER 9 2 25 JER 9 1;JER 37 4 1 JER 37 4;JER 37 4 1 JER 37 5;JER 37 5 16 JER 37 6;EZK 2 9 1 EZK 2 9;EZK 2 9 1 EZK 2 10;EZK 20 45 5 EZK 21 1;EZK 21 1 32 EZK 21 6;DAN 3 24 67 S3Y 1 1;DAN 3 91 10 DAN 3 24;DAN 5 31 1 DAN 6 1;DAN 6 1 28 DAN 6 2;DAN 13 1 64 SUS 1 1;DAN 13 65 1 BEL 1 1;DAN 14 1 1 BEL 1 1;DAN 14 2 40 BEL 1 2;HOS 1 10 2 HOS 2 1;HOS 2 1 22 HOS 2 3;HOS 2 23 1 HOS 2 25;HOS 2 24 1 HOS 2 25;HOS 11 12 1 HOS 12 1;HOS 12 1 14 HOS 12 2;JOL 2 28 5 JOL 3 1;JOL 3 1 21 JOL 4 1;AMO 6 10 1 AMO 6 10;AMO 6 11 1 AMO 6 10;AMO 6 12 4 AMO 6 11;MIC 5 1 1 MIC 4 14;MIC 5 2 9 MIC 5 1;MIC 5 11 1 MIC 5 10;MIC 5 11 1 MIC 5 11;JON 1 17 1 JON 2 1;JON 2 1 10 JON 2 2;NAM 1 15 1 NAM 2 1;NAM 2 1 13 NAM 2 2;HAG 2 1 1 HAG 1 15;HAG 2 2 23 HAG 2 1;ZEC 1 18 4 ZEC 2 1;ZEC 2 1 13 ZEC 2 5;MAL 4 1 6 MAL 3 19;MAT 17 15 12 MAT 17 16;MRK 4 40 1 MRK 4 40;MRK 4 40 1 MRK 4 41;MRK 8 39 1 MRK 9 1;MRK 9 1 49 MRK 9 2;JHN 6 51 1 JHN 6 51;JHN 6 52 1 JHN 6 51;JHN 6 53 20 JHN 6 52;ACT 7 55 1 ACT 7 55;ACT 7 55 1 ACT 7 56;ACT 7 56 4 ACT 7 57;ACT 14 6 1 ACT 14 6;ACT 14 6 1 ACT 14 7;ACT 14 7 21 ACT 14 8;WIS 2 24 1 WIS 2 24;WIS 2 25 1 WIS 2 24;WIS 5 13 1 WIS 5 13;WIS 5 14 1 WIS 5 13;WIS 5 15 10 WIS 5 14;WIS 6 2 20 WIS 6 1;WIS 6 22 1 WIS 6 21;WIS 6 23 1 WIS 6 21;WIS 6 24 4 WIS 6 22;WIS 9 18 1 WIS 9 18;WIS 9 19 1 WIS 9 18;WIS 11 5 1 WIS 11 5;WIS 11 6 1 WIS 11 5;WIS 11 7 21 WIS 11 6;WIS 19 12 1 WIS 19 12;WIS 19 12 1 WIS 19 13;WIS 19 13 7 WIS 19 14;WIS 19 20 1 WIS 19 21;WIS 19 20 1 WIS 19 22;BAR 6 1 72 LJE 1 1;1MA 1 4 1 1MA 1 4;1MA 1 5 1 1MA 1 4;1MA 1 6 26 1MA 1 5;1MA 1 31 1 1MA 1 30;1MA 1 32 1 1MA 1 30;1MA 1 33 3 1MA 1 31;1MA 1 36 1 1MA 1 34;1MA 1 36 1 1MA 1 35;1MA 1 37 1 1MA 1 35;1MA 1 38 9 1MA 1 36;1MA 1 47 1 1MA 1 45;1MA 1 48 1 1MA 1 45;1MA 1 49 19 1MA 1 46;1MA 12 53 1 1MA 12 53;1MA 12 54 1 1MA 12 53;1MA 13 52 1 1MA 13 52;1MA 13 53 1 1MA 13 52;1MA 13 54 1 1MA 13 53;2MA 2 18 1 2MA 2 18;2MA 2 19 1 2MA 2 18;2MA 2 20 14 2MA 2 19;2MA 12 45 1 2MA 12 45;2MA 12 46 1 2MA 12 45;2MA 15 36 1 2MA 15 36;2MA 15 37 1 2MA 15 36;2MA 15 38 3 2MA 15 37;1ES 1 4 1 1ES 1 3;1ES 1 4 1 1ES 1 4;1ES 1 5 1 1ES 1 4;1ES 1 5 1 1ES 1 5;1ES 1 10 1 1ES 1 10;1ES 1 10 1 1ES 1 11;1ES 1 11 1 1ES 1 12;1ES 1 12 1 1ES 1 13;1ES 1 13 1 1ES 1 13;1ES 1 13 1 1ES 1 14;1ES 1 14 1 1ES 1 14;1ES 1 15 1 1ES 1 15;1ES 1 16 1 1ES 1 15;1ES 1 17 1 1ES 1 16;1ES 1 18 1 1ES 1 16;1ES 1 19 32 1ES 1 17;1ES 1 51 1 1ES 1 49;1ES 1 52 1 1ES 1 49;1ES 1 53 6 1ES 1 50;1ES 2 1 1 1ES 2 1;1ES 2 2 1 1ES 2 1;1ES 2 3 1 1ES 2 2;1ES 2 4 1 1ES 2 2;1ES 2 5 1 1ES 2 3;1ES 2 6 1 1ES 2 4;1ES 2 7 1 1ES 2 4;1ES 2 8 1 1ES 2 5;1ES 2 9 1 1ES 2 6;1ES 2 10 1 1ES 2 7;1ES 2 11 1 1ES 2 8;1ES 2 12 1 1ES 2 8;1ES 2 13 1 1ES 2 9;1ES 2 13 1 1ES 2 10;1ES 2 14 1 1ES 2 11;1ES 2 15 1 1ES 2 11;1ES 2 16 4 1ES 2 12;1ES 2 20 1 1ES 2 16;1ES 2 21 1 1ES 2 16;1ES 2 22 1 1ES 2 17;1ES 2 23 1 1ES 2 17;1ES 2 24 1 1ES 2 18;1ES 2 25 1 1ES 2 19;1ES 2 26 1 1ES 2 20;1ES 2 26 1 1ES 2 21;1ES 2 27 1 1ES 2 21;1ES 2 27 1 1ES 2 22;1ES 2 28 1 1ES 2 23;1ES 2 29 1 1ES 2 24;1ES 2 30 1 1ES 2 25;1ES 2 30 1 1ES 2 26;1ES 3 14 1 1ES 3 14;1ES 3 15 1 1ES 3 14;1ES 3 16 1 1ES 3 15;1ES 3 17 1 1ES 3 16;1ES 3 17 1 1ES 3 17;1ES 4 10 1 1ES 4 10;1ES 4 10 1 1ES 4 11;1ES 4 11 1 1ES 4 11;1ES 4 33 1 1ES 4 33;1ES 4 33 1 1ES 4 34;1ES 4 39 1 1ES 4 39;1ES 4 40 1 1ES 4 39;1ES 4 40 1 1ES 4 40;1ES 5 41 1 1ES 5 41;1ES 5 42 1 1ES 5 41;1ES 5 43 11 1ES 5 42;1ES 5 54 1 1ES 5 53;1ES 5 55 1 1ES 5 53;1ES 5 56 1 1ES 5 54;1ES 5 57 1 1ES 5 55;1ES 5 58 1 1ES 5 56;1ES 5 58 1 1ES 5 57;1ES 5 59 1 1ES 5 57;1ES 5 60 1 1ES 5 57;1ES 5 61 12 1ES 5 58;1ES 5 73 1 1ES 5 70;1ES 5 73 1 1ES 5 71;1ES 6 8 1 1ES 6 8;1ES 6 9 1 1ES 6 8;1ES 6 10 25 1ES 6 9;1ES 8 5 1 1ES 8 5;1ES 8 6 1 1ES 8 5;1ES 8 6 1 1ES 8 6;1ES 8 13 1 1ES 8 13;1ES 8 14 1 1ES 8 13;1ES 8 14 1 1ES 8 14;1ES 8 19 1 1ES 8 19;1ES 8 20 1 1ES 8 19;1ES 8 20 1 1ES 8 20;1ES 8 43 1 1ES 8 43;1ES 8 44 1 1ES 8 43;1ES 8 45 5 1ES 8 44;1ES 8 50 1 1ES 8 49;1ES 8 50 1 1ES 8 50;1ES 8 56 1 1ES 8 56;1ES 8 57 1 1ES 8 56;1ES 8 58 5 1ES 8 57;1ES 8 63 1 1ES 8 62;1ES 8 64 1 1ES 8 62;1ES 8 65 1 1ES 8 63;1ES 8 66 1 1ES 8 63;1ES 8 67 19 1ES 8 64;1ES 8 86 1 1ES 8 83;1ES 8 86 1 1ES 8 84;1ES 8 87 1 1ES 8 84;1ES 8 88 5 1ES 8 85;1ES 8 93 1 1ES 8 90;1ES 8 94 1 1ES 8 90;1ES 8 95 1 1ES 8 91;1ES 8 96 1 1ES 8 92;2ES 3 1 36 EZA 1 1;2ES 4 1 52 EZA 2 1;2ES 5 1 56 EZA 3 1;2ES 6 1 59 EZA 4 1;2ES 7 1 35 EZA 5 1;2ES 7 106 35 EZA 5 36;2ES 8 1 63 EZA 6 1;2ES 9 1 47 EZA 7 1;2ES 10 1 60 EZA 8 1;2ES 11 1 46 EZA 9 1;2ES 12 1 51 EZA 10 1;2ES 13 1 58 EZA 11 1;2ES 14 1 48 EZA 12 1;DAG 1 1 21 DAN 1 1;DAG 2 1 49 DAN 2 1;DAG 3 24 29 S3Y 1 1;DAG 3 54 1 S3Y 1 33;DAG 3 55 1 S3Y 1 32;DAG 3 56 2 S3Y 1 34;DAG 3 58 1 S3Y 1 37;DAG 3 59 1 S3Y 1 36;DAG 3 60 31 S3Y 1 38;DAG 3 91 7 DAN 3 24;DAG 4 1 3 DAN 3 31;DAG 4 4 34 DAN 4 1;DAG 5 1 31 DAN 5 1;DAG 6 1 28 DAN 6 1;DAG 7 1 28 DAN 7 1;DAG 8 1 27 DAN 8 1;DAG 9 1 27 DAN 9 1;DAG 10 1 21 DAN 10 1;DAG 11 1 45 DAN 11 1;DAG 12 1 13 DAN 12 1"],t.w)
B.f_={"'s":0,"'S":1,"\u2019s":2,"\u2019S":3,"\u2019":4,"\u2018":5,"\xb4":6,"`":7,"\u201d":8,"\u201c":9,"''":10,"``":11,"\xb4\xb4":12,"\u201e":13,"\xbb":14,"\xab":15,"\u2018\u2018":16,"\u2019\u2019":17,"\uff1f":18,"\uff01":19,"\uff0c":20,"\uff1b":21,"\uff1a":22,"\u3002":23,"\u0964":24,"\u2026":25,"\u2014":26,"\u2013":27,"--":28,"---":29,"\u2014\u2014":30,"\u20ac":31,"\xa3":32,"\xa5":33,"\u0e3f":34,US$:35,C$:36,A$:37,"\u20ba":38,"\u20b9":39,"\u09f3":40,"\u20a9":41,Mex$:42,"\u20a3":43,"E\xa3":44}
B.ez=new A.a8(B.f_,["'s","'s","'s","'s","'","'","'","'",'"','"','"','"','"','"','"','"','"','"',"?","!",",",";",":",".",".","...","-","-","-","-","-","$","$","$","$","$","$","$","$","$","$","$","$","$","$"],t.w)
B.ah=new A.b8([0,B.S,8,B.au,12,B.av,14,B.aw,93,B.a9,95,B.ax],A.ap("b8<b,cZ>"))
B.eT={self_attn_layer_norm:0,encoder_attn_layer_norm:1,final_layer_norm:2,fc1:3,fc2:4}
B.eA=new A.a8(B.eT,["attn_ln","cross_ln","ffn_ln","ffn_up","ffn_down"],t.w)
B.eQ={ADP:0,CCONJ:1,SCONJ:2,PROPN:3,PART:4,PUNCT:5,SPACE:6,SYM:7,X:8}
B.eB=new A.a8(B.eQ,["prep","conj","conj","name","ptcl","","","",""],t.w)
B.fd={"\u03b1":0,"\u03b2":1,"\u03b3":2,"\u03b4":3,"\u03b5":4,"\u03b6":5,"\u03b7":6,"\u03b8":7,"\u03b9":8,"\u03ba":9,"\u03bb":10,"\u03bc":11,"\u03bd":12,"\u03be":13,"\u03bf":14,"\u03c0":15,"\u03c1":16,"\u03c3":17,"\u03c2":18,"\u03c4":19,"\u03c5":20,"\u03c6":21,"\u03c7":22,"\u03c8":23,"\u03c9":24}
B.eC=new A.a8(B.fd,["a","b","g","d","e","z","\u0113","th","i","k","l","m","n","x","o","p","r","s","s","t","y","ph","ch","ps","\u014d"],t.w)
B.eX={lemma:0,pos:1,morph:2,strong:3,gloss:4,greek:5,translit:6}
B.eD=new A.a8(B.eX,["lemma","pos","morph","strongnumberx","gloss","greek","transliteration"],t.w)
B.fp={GEN:0,EXO:1,LEV:2,NUM:3,DEU:4,JOS:5,JDG:6,RUT:7,"1SA":8,"2SA":9,"1KI":10,"2KI":11,"1CH":12,"2CH":13,EZR:14,NEH:15,EST:16,JOB:17,PSA:18,PRO:19,ECC:20,SNG:21,ISA:22,JER:23,LAM:24,EZK:25,DAN:26,HOS:27,JOL:28,AMO:29,OBA:30,JON:31,MIC:32,NAM:33,HAB:34,ZEP:35,HAG:36,ZEC:37,MAL:38,TOB:39,JDT:40,WIS:41,SIR:42,BAR:43,LJE:44,SUS:45,BEL:46,"1MA":47,"2MA":48,"3MA":49,"4MA":50,"1ES":51,"2Esd":52,ODA:53,PSS:54,SusTh:55,DanTh:56,BelTh:57,MAT:58,MRK:59,LUK:60,JHN:61,ACT:62,ROM:63,"1CO":64,"2CO":65,GAL:66,EPH:67,PHP:68,COL:69,"1TH":70,"2TH":71,"1TI":72,"2TI":73,TIT:74,PHM:75,HEB:76,JAS:77,"1PE":78,"2PE":79,"1JN":80,"2JN":81,"3JN":82,JUD:83,REV:84}
B.eE=new A.a8(B.fp,["Genesis","Exodus","Leviticus","Numbers","Deuteronomy","Joshua","Judges","Ruth","1 Samuel","2 Samuel","1 Kings","2 Kings","1 Chronicles","2 Chronicles","Ezra","Nehemiah","Esther","Job","Psalms","Proverbs","Ecclesiastes","Song of Songs","Isaiah","Jeremiah","Lamentations","Ezekiel","Daniel","Hosea","Joel","Amos","Obadiah","Jonah","Micah","Nahum","Habakkuk","Zephaniah","Haggai","Zechariah","Malachi","Tobit","Judith","Wisdom","Sirach","Baruch","Letter of Jeremiah","Susanna","Bel and the Dragon","1 Maccabees","2 Maccabees","3 Maccabees","4 Maccabees","1 Esdras","2 Esdras","Odes","Psalms of Solomon","Susanna (Theodotion)","Daniel (Theodotion)","Bel (Theodotion)","Matthew","Mark","Luke","John","Acts","Romans","1 Corinthians","2 Corinthians","Galatians","Ephesians","Philippians","Colossians","1 Thessalonians","2 Thessalonians","1 Timothy","2 Timothy","Titus","Philemon","Hebrews","James","1 Peter","2 Peter","1 John","2 John","3 John","Jude","Revelation"],t.w)
B.b3=new A.b8([1614,"a",1615,"u",1616,"i",1611,"an",1612,"un",1613,"in"],t.sr)
B.B=new A.a8(B.L,[],t.w)
B.eG=new A.a8(B.L,[],t.hq)
B.eF=new A.a8(B.L,[],A.ap("a8<c,da?>"))
B.b4=new A.a8(B.L,[],A.ap("a8<A?,A?>"))
B.eI=new A.b8([1608,"v",1579,"s\u0331",1584,"\u1e95",1590,"\u017c"],t.sr)
B.eZ={GEN:0,EXO:1,LEV:2,NUM:3,DEU:4,JOS:5,JDG:6,RUT:7,"1SA":8,"2SA":9,"1KI":10,"2KI":11,"1CH":12,"2CH":13,EZR:14,NEH:15,EST:16,JOB:17,PSA:18,PRO:19,ECC:20,SNG:21,ISA:22,JER:23,LAM:24,EZK:25,DAN:26,HOS:27,JOL:28,AMO:29,OBA:30,JON:31,MIC:32,NAM:33,HAB:34,ZEP:35,HAG:36,ZEC:37,MAL:38,TOB:39,JDT:40,WIS:41,SIR:42,BAR:43,LJE:44,SUS:45,BEL:46,"1MA":47,"2MA":48,"3MA":49,"4MA":50,"1ES":51,ODA:52,PSS:53,MAT:54,MRK:55,LUK:56,JHN:57,ACT:58,ROM:59,"1CO":60,"2CO":61,GAL:62,EPH:63,PHP:64,COL:65,"1TH":66,"2TH":67,"1TI":68,"2TI":69,TIT:70,PHM:71,HEB:72,JAS:73,"1PE":74,"2PE":75,"1JN":76,"2JN":77,"3JN":78,JUD:79,REV:80}
B.b5=new A.a8(B.eZ,["Gen Gn Genesis 1Mose","Ex Exod Exodus 2Mose","Lev Lv Leviticus 3Mose","Num Nm Numbers Numeri 4Mose","Deut Dtn Dt Deuteronomy Deuteronomium 5Mose","Josh Jos Joshua Josua","Judg Ri Judges Richter Jdc Idc","Ruth Rut Ru Rt","1Sam 1Samuel 1Kgdms 1Sm 1Rg","2Sam 2Samuel 2Kgdms 2Sm 2Rg","1Kgs 1K\xf6n 1Kings 1K\xf6nige 3Kgdms 3Rg","2Kgs 2K\xf6n 2Kings 2K\xf6nige 4Kgdms 4Rg","1Chr 1Chronicles 1Chronik 1Par","2Chr 2Chronicles 2Chronik 2Par","Ezra Esr Esra","Neh Nehemiah Nehemia","Esth Est Esther Ester","Job Ijob Hiob Hi Jb Iob","Ps Pss Psalm Psalms Psalmen","Prov Spr Proverbs Spr\xfcche Prv","Eccl Koh Qoh Ecclesiastes Kohelet Prediger Ecl","Song Hld Cant Hoheslied Ct","Isa Jes Isaiah Jesaja Is","Jer Jeremiah Jeremia Jr Ier","Lam Klgl Lamentations Klagelieder","Ezek Ez Ezekiel Ezechiel Hesekiel","Dan Dn Daniel","Hos Hosea Os","Joel Jl Ioel","Amos Am","Obad Obd Obadiah Obadja Abd","Jonah Jona Ion","Mic Mi Micah Micha","Nah Nahum Na","Hab Habakkuk Habakuk","Zeph Zef Zephaniah Zefanja So Soph","Hag Haggai Agg","Zech Sach Zechariah Sacharja Za","Mal Malachi Maleachi","Tob Tobit Tb","Jdt Judith Judit","Wis Weish Wisdom Weisheit Sap","Sir Sirach Ecclesiasticus","Bar Baruch","EpJer","Sus Susanna","Bel","1Macc 1Makk 1Mcc","2Macc 2Makk 2Mcc","3Macc 3Makk","4Macc 4Makk","1Esd","Odes","PssSol","Matt Mt Matthew Matth\xe4us","Mark Mk Mr Markus Mc","Luke Lk Lukas Lc","John Joh Jn Johannes Jo Io","Acts Apg Apostelgeschichte","Rom R\xf6m Romans R\xf6mer Rm","1Cor 1Kor 1Corinthians 1Korinther","2Cor 2Kor 2Corinthians 2Korinther","Gal Galatians Galater","Eph Ephesians Epheser","Phil Philippians Philipper","Col Kol Colossians Kolosser","1Thess 1Thessalonians 1Thessalonicher","2Thess 2Thessalonians 2Thessalonicher","1Tim 1Timothy 1Timotheus 1Tm","2Tim 2Timothy 2Timotheus 2Tm","Titus Tit Tt","Phlm Philemon","Heb Hebr Hebrews Hebr\xe4er Hbr","Jas Jak James Jakobus Jac Iac","1Pet 1Petr 1Peter 1Petrus 1Pt","2Pet 2Petr 2Peter 2Petrus 2Pt","1John 1Joh 1Johannes 1Jo 1Io","2John 2Joh 2Johannes 2Jo 2Io","3John 3Joh 3Johannes 3Jo 3Io","Jude Jud Judas Iud","Rev Offb Apk Revelation Offenbarung Apc Apoc"],t.w)
B.f2={IS_ALPHA:0,IS_ASCII:1,IS_DIGIT:2,IS_LOWER:3,IS_PUNCT:4,IS_SPACE:5,IS_TITLE:6,IS_UPPER:7,LIKE_URL:8,LIKE_NUM:9,LIKE_EMAIL:10,IS_STOP:11,IS_OOV_DEPRECATED:12,IS_BRACKET:13,IS_QUOTE:14,IS_LEFT_PUNCT:15,IS_RIGHT_PUNCT:16,IS_CURRENCY:17,FLAG19:18,FLAG20:19,FLAG21:20,FLAG22:21,FLAG23:22,FLAG24:23,FLAG25:24,FLAG26:25,FLAG27:26,FLAG28:27,FLAG29:28,FLAG30:29,FLAG31:30,FLAG32:31,FLAG33:32,FLAG34:33,FLAG35:34,FLAG36:35,FLAG37:36,FLAG38:37,FLAG39:38,FLAG40:39,FLAG41:40,FLAG42:41,FLAG43:42,FLAG44:43,FLAG45:44,FLAG46:45,FLAG47:46,FLAG48:47,FLAG49:48,FLAG50:49,FLAG51:50,FLAG52:51,FLAG53:52,FLAG54:53,FLAG55:54,FLAG56:55,FLAG57:56,FLAG58:57,FLAG59:58,FLAG60:59,FLAG61:60,FLAG62:61,FLAG63:62,ID:63,ORTH:64,LOWER:65,NORM:66,SHAPE:67,PREFIX:68,SUFFIX:69,LENGTH:70,CLUSTER:71,LEMMA:72,POS:73,TAG:74,DEP:75,ENT_IOB:76,ENT_TYPE:77,HEAD:78,SENT_START:79,SPACY:80,PROB:81,LANG:82,ADJ:83,ADP:84,ADV:85,AUX:86,CONJ:87,CCONJ:88,DET:89,INTJ:90,NOUN:91,NUM:92,PART:93,PRON:94,PROPN:95,PUNCT:96,SCONJ:97,SYM:98,VERB:99,X:100,EOL:101,SPACE:102,PERSON:103,NORP:104,FACILITY:105,ORG:106,GPE:107,LOC:108,PRODUCT:109,EVENT:110,WORK_OF_ART:111,LANGUAGE:112,LAW:113,DATE:114,TIME:115,PERCENT:116,MONEY:117,QUANTITY:118,ORDINAL:119,CARDINAL:120,acomp:121,advcl:122,advmod:123,agent:124,amod:125,appos:126,attr:127,aux:128,auxpass:129,cc:130,ccomp:131,complm:132,conj:133,cop:134,csubj:135,csubjpass:136,dep:137,det:138,dobj:139,expl:140,hmod:141,hyph:142,infmod:143,intj:144,iobj:145,mark:146,meta:147,neg:148,nmod:149,nn:150,npadvmod:151,nsubj:152,nsubjpass:153,num:154,number:155,oprd:156,obj:157,obl:158,parataxis:159,partmod:160,pcomp:161,pobj:162,poss:163,possessive:164,preconj:165,prep:166,prt:167,punct:168,quantmod:169,relcl:170,rcmod:171,root:172,xcomp:173,acl:174,ENT_KB_ID:175,MORPH:176,ENT_ID:177,IDX:178,_:179}
B.b6=new A.a8(B.f2,[1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31,32,33,34,35,36,37,38,39,40,41,42,43,44,45,46,47,48,49,50,51,52,53,54,55,56,57,58,59,60,61,62,63,64,65,66,67,68,69,70,71,72,73,74,75,76,77,78,79,80,81,82,83,84,85,86,87,88,89,90,91,92,93,94,95,96,97,98,99,100,101,102,103,380,381,382,383,384,385,386,387,388,389,390,391,392,393,394,395,396,397,398,399,400,401,402,403,404,405,406,407,408,409,410,411,412,413,414,415,416,417,418,419,420,421,422,423,424,425,426,427,428,429,430,431,432,433,434,435,436,437,438,439,440,441,442,443,444,445,446,447,448,449,450,451,452,453,454,455,456],t.hq)
B.fw={lemma:0,pos:1,morph:2,strong:3,gloss:4,role:5}
B.eJ=new A.a8(B.fw,["lemma","class","morph","strong","gloss","role"],t.w)
B.eK=new A.b8([84,"ADJ",85,"ADP",86,"ADV",87,"AUX",88,"CONJ",89,"CCONJ",90,"DET",91,"INTJ",92,"NOUN",93,"NUM",94,"PART",95,"PRON",96,"PROPN",97,"PUNCT",98,"SCONJ",99,"SYM",100,"VERB",101,"X",102,"EOL",103,"SPACE"],t.sr)
B.fb={q_proj:0,k_proj:1,v_proj:2,out_proj:3}
B.eM=new A.a8(B.fb,["q","k","v","o"],t.w)
B.fz=new A.m(0,0)
B.bi=new A.m(0,-1)
B.fA=new A.m(0,null)
B.fO=new A.m("cls","[CLS]")
B.iF=new A.eF(1,1)
B.fZ=new A.m("separator","[SEP]")
B.h_=new A.m("sep","[SEP]")
B.h4=new A.m("unknown","[UNK]")
B.ak=new A.aL('"',1,"DOUBLE_QUOTE")
B.hc=new A.m("",B.ak)
B.he=new A.m("padding","[PAD]")
B.hg=new A.aD(0,1,0)
B.hi=new A.aD(1,0,0)
B.iG=new A.p8(1,"sameOrigin")
B.f0={absque:0,abusque:1,adaeque:2,adusque:3,aeque:4,antique:5,atque:6,circumundique:7,conseque:8,cuicumque:9,cuique:10,cuiuscumque:11,cuiusque:12,cumque:13,cunque:14,denique:15,deque:16,donique:17,hucusque:18,inique:19,inseque:20,itaque:21,longinque:22,namque:23,neque:24,oblique:25,peraeque:26,pleraeque:27,pleramque:28,pleraque:29,plerarumque:30,plerasque:31,plerique:32,plerisque:33,pleroque:34,plerorumque:35,plerosque:36,plerumque:37,plerusque:38,praecoque:39,propinque:40,quacumque:41,quaecumque:42,quaeque:43,qualiscumque:44,quamcumque:45,quamque:46,quandocumque:47,quandoque:48,quantuluscumque:49,quantumcumque:50,quantuscumque:51,quaque:52,quarumcumque:53,quarumque:54,quascumque:55,quasque:56,quemcumque:57,quemque:58,quibuscumque:59,quibusque:60,quicque:61,quicumque:62,quidcumque:63,quidque:64,quinque:65,quique:66,quisque:67,quocumque:68,quodcumque:69,quodque:70,quomodocumque:71,quomque:72,quoque:73,quorumcumque:74,quorumque:75,quoscumque:76,quosque:77,quotacumque:78,quotcumque:79,quotienscumque:80,quotiensque:81,quotusquisque:82,quousque:83,relinque:84,simulatque:85,torque:86,ubicumque:87,ubique:88,unamquamque:89,unaquaeque:90,unaquaque:91,undecumque:92,undique:93,unicuique:94,uniuscuiusque:95,unoquoque:96,unumquemque:97,unumquidque:98,unumquodque:99,unusquisque:100,usque:101,usquequaque:102,utcumque:103,utercumque:104,uterque:105,utique:106,utraeque:107,utramque:108,utraque:109,utrarumque:110,utrasque:111,utrimque:112,utrique:113,utrisque:114,utriusque:115,utrobique:116,utroque:117,utrorumque:118,utrosque:119,utrubique:120,utrumque:121}
B.hs=new A.ah(B.f0,122,t.M)
B.fu={FRT:0,BAK:1,OTH:2,INT:3,CNC:4,GLO:5,TDX:6,NDX:7,XXA:8,XXB:9,XXC:10,XXD:11,XXE:12,XXF:13,XXG:14}
B.ht=new A.ah(B.fu,15,t.M)
B.f4={admiror:0,adulor:1,aerumnor:2,aemulor:3,altercor:4,amplector:5,ancillor:6,arbitror:7,architector:8,assentor:9,auspicor:10,auxilior:11,auocor:12,bacchor:13,calumnior:14,causor:15,celor:16,cogitor:17,comitor:18,commentor:19,comminiscor:20,comprecor:21,conor:22,contemplor:23,conuiuor:24,criminor:25,cunctor:26,demiror:27,depopulor:28,deprecor:29,detestor:30,dignor:31,dominor:32,eluctor:33,emulor:34,epulor:35,exhereditor:36,exsecror:37,fabricor:38,fabulor:39,faneror:40,for:41,frustror:42,furor:43,glorior:44,gratulor:45,hortor:46,hospitior:47,imitor:48,immoror:49,imprecor:50,indignor:51,insidior:52,interpretor:53,iocor:54,irascor:55,laetor:56,lamentor:57,latrocinor:58,luctor:59,machinor:60,meditor:61,mercor:62,metor:63,minitor:64,minor:65,miror:66,misereor:67,moderor:68,modulor:69,moror:70,mutuor:71,negotior:72,nidulor:73,nugor:74,obstetricor:75,obtrector:76,ominor:77,opinor:78,oscitor:79,osculor:80,pabulor:81,palor:82,parasitor:83,peregrinor:84,periclitor:85,philosophor:86,pigneror:87,populor:88,praedor:89,precor:90,prosternor:91,ratiocinor:92,rimor:93,rusticor:94,sciscitor:95,scrutor:96,sector:97,sermocinor:98,solor:99,spatior:100,speculor:101,stipulor:102,stomachor:103,suffragor:104,suspicor:105,testificor:106,testor:107,tumultuor:108,tutor:109,uador:110,uagor:111,ueneror:112,uersor:113,uociferor:114,confiteor:115,fateor:116,liceor:117,mereor:118,polliceor:119,profiteor:120,reor:121,tueor:122,uereor:123,adipiscor:124,complector:125,consequor:126,defungor:127,egredior:128,eloquor:129,experior:130,fruor:131,fungor:132,gradior:133,labor:134,loquor:135,morior:136,nanciscor:137,nascor:138,nitor:139,obliuiscor:140,obsequor:141,paciscor:142,pascor:143,patior:144,perfruor:145,perfungor:146,persequor:147,plector:148,proficiscor:149,queror:150,reminiscor:151,reuertor:152,ringor:153,sequor:154,ulciscor:155,utor:156,uescor:157,assentior:158,blandior:159,largior:160,metior:161,molior:162,opperior:163,ordior:164,orior:165,partior:166,potior:167,sortior:168}
B.hu=new A.ah(B.f4,169,t.M)
B.ff={'"':0,"\u201d":1,"'":2,"\u2019":3,"\xbb":4,"\u203a":5}
B.bk=new A.ah(B.ff,6,t.M)
B.eS={text:0,after:1,form:2,word:3}
B.hv=new A.ah(B.eS,4,t.M)
B.hw=new A.d3([39,700,702,703,8217,8216,8125,8127,173,8203,8204,8205,8206,8207,8288,65279,1600,1470,1472,1475,1478,1523,1524],A.ap("d3<b>"))
B.eV={"verb/deponent":0,"verb/semideponent":1,"verb/impersonal":2}
B.hx=new A.ah(B.eV,3,t.M)
B.fi={"CRC32 check failed":0,"CRC64 check failed":1,"SHA-256 check failed":2,"Block check failed":3}
B.hy=new A.ah(B.fi,4,t.M)
B.br=new A.c0(0,"ATTRIBUTE")
B.Y=new A.d3([B.br],t.pa)
B.fx={refers:0,subject:1,frame:2,head:3}
B.hz=new A.ah(B.fx,4,t.M)
B.fy={fa:0,fas:1,per:2}
B.hA=new A.ah(B.fy,3,t.M)
B.fs={f:0,fr:1,fe:2,xo:3}
B.hB=new A.ah(B.fs,4,t.M)
B.fe={ADP:0,CCONJ:1,SCONJ:2,PART:3,PRON:4,DET:5,AUX:6}
B.hC=new A.ah(B.fe,7,t.M)
B.fm={'"':0,"'":1,"\u201c":2,"\u2018":3,"\xab":4,"\u2039":5}
B.hD=new A.ah(B.fm,6,t.M)
B.hE=new A.ah(B.L,0,A.ap("ah<b>"))
B.f8={PUNCT:0,NUM:1,SYM:2,X:3}
B.bl=new A.ah(B.f8,4,t.M)
B.fj={TOB:0,JDT:1,WIS:2,SIR:3,BAR:4,LJE:5,SUS:6,BEL:7,"1MA":8,"2MA":9,"3MA":10,"4MA":11,"1ES":12,ODA:13,PSS:14}
B.hF=new A.ah(B.fj,15,t.M)
B.Z=new A.c0(1,"CDATA")
B.a1=new A.c0(2,"COMMENT")
B.O=new A.c0(7,"ELEMENT")
B.a_=new A.c0(11,"PROCESSING")
B.a0=new A.c0(12,"TEXT")
B.bm=new A.d3([B.Z,B.a1,B.O,B.a_,B.a0],t.pa)
B.fq={"\u201d":0,"\u2019":1,"\xbb":2,"\u203a":3}
B.hG=new A.ah(B.fq,4,t.M)
B.eR={".":0,"!":1,"?":2,":":3,";":4}
B.hH=new A.ah(B.eR,5,t.M)
B.al=new A.c0(3,"DECLARATION")
B.am=new A.c0(4,"DOCUMENT_TYPE")
B.bn=new A.d3([B.Z,B.a1,B.al,B.am,B.O,B.a_,B.a0],t.pa)
B.fv={status:0,page:1}
B.hI=new A.ah(B.fv,2,t.M)
B.eW={"-":0,"\u2014":1,"\u2013":2,"\u2010":3,"\u2011":4}
B.bo=new A.ah(B.eW,5,t.M)
B.f5={gloss:0,sense:1,domain:2}
B.ai=new A.ah(B.f5,3,t.M)
B.fk={".":0,"!":1,"?":2,";":3}
B.bp=new A.ah(B.fk,4,t.M)
B.hJ=new A.hU("_clientToken@package:http/src/client.dart")
B.i3=A.cG("h5")
B.i4=A.cG("xj")
B.i5=A.cG("ac")
B.i6=A.cG("f4")
B.i7=A.cG("hi")
B.i8=A.cG("ef")
B.i9=A.cG("nH")
B.ia=A.cG("A")
B.ib=A.cG("qn")
B.ic=A.cG("kH")
B.id=A.cG("qo")
B.ie=A.cG("ax")
B.bq=new A.hZ(!1)
B.ig=new A.hZ(!0)
B.ih=new A.aL("'",0,"SINGLE_QUOTE")
B.ii=new A.c0(5,"DOCUMENT")
B.I=new A.i6(0,"none")
B.bs=new A.i6(1,"zipCrypto")
B.bt=new A.i6(2,"aes")
B.by=new A.u3(null)})();(function staticFields(){$.tl=null
$.c5=A.d([],t.tl)
$.zE=null
$.oZ=0
$.kn=A.GS()
$.z4=null
$.z3=null
$.Bw=null
$.Bf=null
$.BI=null
$.vJ=null
$.ws=null
$.yr=null
$.tN=A.d([],A.ap("p<h<A>?>"))
$.fO=null
$.j5=null
$.j6=null
$.ya=!1
$.V=B.v
$.zY=""
$.zZ=null
$.B8=null
$.y5=null
$.bn=0
$.zy=A.w(t.N,A.ap("da"))})();(function lazyInitializers(){var s=hunkHelpers.lazyFinal
s($,"JV","C0",()=>A.vV("_$dart_dartClosure"))
s($,"JU","x3",()=>A.vV("_$dart_dartClosure_dartJSInterop"))
s($,"Kv","mB",()=>A.kd(0))
s($,"Lh","CS",()=>B.v.dL(B.v,A.ap("aw<~>()").a(new A.wI()),A.ap("aw<~>")))
s($,"L4","CN",()=>A.d([new J.jQ()],A.ap("p<hK>")))
s($,"Kf","Cc",()=>A.df(A.qm({
toString:function(){return"$receiver$"}})))
s($,"Kg","Cd",()=>A.df(A.qm({$method$:null,
toString:function(){return"$receiver$"}})))
s($,"Kh","Ce",()=>A.df(A.qm(null)))
s($,"Ki","Cf",()=>A.df(function(){var $argumentsExpr$="$arguments$"
try{null.$method$($argumentsExpr$)}catch(r){return r.message}}()))
s($,"Kl","Ci",()=>A.df(A.qm(void 0)))
s($,"Km","Cj",()=>A.df(function(){var $argumentsExpr$="$arguments$"
try{(void 0).$method$($argumentsExpr$)}catch(r){return r.message}}()))
s($,"Kk","Ch",()=>A.df(A.zU(null)))
s($,"Kj","Cg",()=>A.df(function(){try{null.$method$}catch(r){return r.message}}()))
s($,"Ko","Cl",()=>A.df(A.zU(void 0)))
s($,"Kn","Ck",()=>A.df(function(){try{(void 0).$method$}catch(r){return r.message}}()))
s($,"Ks","yC",()=>A.F_())
s($,"JY","eR",()=>$.CS())
s($,"JX","C1",()=>A.F7(!1,B.v,t.v))
s($,"KC","Cu",()=>A.kd(4096))
s($,"KA","Cs",()=>new A.tW().$0())
s($,"KB","Ct",()=>new A.tV().$0())
s($,"Ku","yD",()=>A.E5(A.ak(A.d([-2,-2,-2,-2,-2,-2,-2,-2,-2,-2,-2,-2,-2,-2,-2,-2,-2,-2,-2,-2,-2,-2,-2,-2,-2,-2,-2,-2,-2,-2,-2,-2,-2,-2,-2,-2,-2,-1,-2,-2,-2,-2,-2,62,-2,62,-2,63,52,53,54,55,56,57,58,59,60,61,-2,-2,-2,-1,-2,-2,-2,0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,-2,-2,-2,-2,63,-2,26,27,28,29,30,31,32,33,34,35,36,37,38,39,40,41,42,43,44,45,46,47,48,49,50,51,-2,-2,-2,-2,-2],t.t))))
s($,"Kt","Cp",()=>A.kd(0))
s($,"Kx","Cq",()=>A.t("^[\\-\\.0-9A-Z_a-z~]*$",!0,!1,!1))
s($,"KP","mC",()=>A.e4(B.ia))
s($,"K9","x5",()=>{A.En()
return $.oZ})
s($,"JW","yz",()=>A.Du(B.p.gA(A.E6(A.d([1],t.t))),0,null).getInt8(0)===1?B.P:B.a5)
s($,"JQ","BX",()=>A.kd(0))
s($,"JS","BZ",()=>A.kd(0))
s($,"JR","BY",()=>A.E3(0))
s($,"K3","C5",()=>A.xo(B.ei,!1))
s($,"K2","C4",()=>A.xo(B.e6,!1))
s($,"Lk","CT",()=>A.oE(B.dh))
s($,"Ll","CU",()=>A.oE(B.dy))
s($,"Lm","CV",()=>A.xA(B.dV))
s($,"Ln","CW",()=>A.oE(B.dM))
s($,"Lo","CX",()=>A.xA(B.dj))
s($,"Lp","CY",()=>{var r,q=A.d([],t.t)
for(r=0;r<=31;++r)q.push(B.c.ai(1,r))
return A.oE(q)})
s($,"Lq","CZ",()=>{var r,q=A.d([],t.t)
for(r=0;r<=31;++r)q.push(r)
return A.xA(q)})
s($,"Lu","yQ",()=>A.d([$.CU(),$.CY(),$.CW()],A.ap("p<kH>")))
s($,"Lv","yR",()=>A.d([$.CV(),$.CZ(),$.CX()],t.k))
s($,"Lj","yP",()=>A.G3())
s($,"Lr","D_",()=>A.xz(B.ed))
s($,"Ls","D0",()=>A.xz(B.ee))
s($,"Lt","D1",()=>A.xz(B.dE))
s($,"Lb","yL",()=>A.AE(!0))
s($,"Lc","yM",()=>A.AE(!1))
s($,"L8","JO",()=>A.AD(!0))
s($,"L9","JP",()=>A.AD(!1))
s($,"KU","CG",()=>A.t("\\p{Mn}",!0,!1,!0))
s($,"K8","C8",()=>A.hu(B.a.aJ(B.b0,11),t.N))
s($,"KT","yH",()=>A.t("^\\p{L}+$",!0,!1,!0))
s($,"KS","CF",()=>A.t("\\p{L}",!0,!1,!0))
s($,"KG","x7",()=>A.t("\\p{Uppercase}",!0,!1,!0))
s($,"KL","CA",()=>A.t("[\\p{Nd}\\u00B2\\u00B3\\u00B9\\u1369-\\u1371\\u19DA\\u2070\\u2074-\\u2079\\u2080-\\u2089\\u2460-\\u2468\\u2474-\\u247C\\u2488-\\u2490\\u24EA\\u24F5-\\u24FD\\u24FF\\u2776-\\u277E\\u2780-\\u2788\\u278A-\\u2792\\u{10A40}-\\u{10A43}\\u{10E60}-\\u{10E68}\\u{11052}-\\u{1105A}\\u{1F100}-\\u{1F10A}]",!0,!1,!0))
s($,"L2","yK",()=>A.t("^\\p{P}*$",!0,!1,!0))
s($,"La","x9",()=>A.t("^[\\t-\\r\\x1C-\\x1F \\x85\\xA0\\u1680\\u2000-\\u200A\\u2028\\u2029\\u202F\\u205F\\u3000]+$",!0,!1,!1))
s($,"KH","Cx",()=>A.t("\\p{Cased}",!0,!1,!0))
s($,"KR","CE",()=>A.t("\\p{Case_Ignorable}",!0,!1,!0))
s($,"K5","C7",()=>{var r=t.s,q=A.d([],r),p=A.d(["que","ue","ne"],r),o=A.d(["\u0648\u0627\u0644","\u0641\u0627\u0644","\u0628\u0627\u0644","\u0643\u0627\u0644","\u0644\u0644","\u0627\u0644","\u0648\u0644","\u0641\u0644","\u0648\u0628","\u0641\u0628","\u0648\u0633","\u0641\u0633","\u0648","\u0641","\u0628","\u0644","\u0643","\u0633","\u0627"],r)
return A.ay(["latin",new A.fC(p,q),"arabic",new A.fC(A.d(["\u0647\u0645\u0627","\u0643\u0645\u0627","\u0647\u0645","\u0647\u0646","\u0643\u0645","\u0643\u0646","\u0647\u0627","\u0646\u0627","\u0646\u064a","\u0647","\u0643","\u064a"],r),o)],t.N,A.ap("+after,before(h<c>,h<c>)"))})
s($,"L5","CO",()=>A.t("[.;:?!\xb7]",!0,!1,!1))
s($,"KJ","Cy",()=>new A.jF(new WeakMap(),A.ap("jF<aJ<b>>")))
s($,"Ke","Cb",()=>A.t("[.;:!?\xb7\u2026\u061b\u061f\u06d4\u05c3]",!0,!1,!1))
s($,"Kd","Ca",()=>A.t("[,\u060c\u2013\u2014(]",!0,!1,!1))
s($,"KI","yF",()=>{var r,q,p,o,n,m,l=t.N,k=A.w(l,l)
for(r=B.b5.gar(),r=r.gu(r);r.k();){q=r.gn()
p=A.w(l,l)
o=q.a
p.m(0,B.b.jJ(o),o)
for(q=q.b.split(" "),n=q.length,m=0;m<n;++m)p.m(0,B.b.jJ(q[m]),o)
k.F(0,p)}return k})
s($,"KF","Cw",()=>A.t("^\\s*((?:[1-5]\\s*\\.?\\s*)?\\p{L}[\\p{L}\\d]*|[1-4][A-Z]{2})\\.?\\s*(?:(\\d+)(?:\\s*[,.:]\\s*(\\d+\\p{Ll}?))?)?\\s*$",!0,!1,!0))
s($,"KX","x8",()=>{var r,q,p=A.d([],t.s)
for(r=B.b5.gae(),r=r.gu(r);r.k();){q=r.gn()
if(!B.hF.q(0,q))p.push(q)}return p})
s($,"KY","CH",()=>A.j3(B.dD))
s($,"L3","CM",()=>A.ay(["latin",A.j3(B.dJ),"german",A.j3(B.e5),"greek",A.j3(B.dA),"hebrew",A.j3(B.eb),"arabic",A.j3(B.dP)],t.N,A.ap("h<+(p6,c)>")))
s($,"KZ","CI",()=>{var r,q,p,o,n=A.w(t.S,t.m)
for(r=0;r<4104;r+=4){q=B.w[r]
p=r+1
if(!(p<4104))return A.a(B.w,p)
p=B.w[p]
o=r+2
if(!(o<4104))return A.a(B.w,o)
n.m(0,q,new A.m(p,B.w[o]))}return n})
s($,"L7","CQ",()=>{var r,q,p,o=t.S
o=A.w(o,o)
for(r=0;r<66;r+=2){q=B.ad[r]
p=r+1
if(!(p<66))return A.a(B.ad,p)
o.m(0,q,B.ad[p])}return o})
s($,"KK","Cz",()=>{var r,q,p,o=A.w(t.m,t.S)
for(r=0;r<4104;r+=4){q=r+3
if(!(q<4104))return A.a(B.w,q)
if(B.w[q]===1){q=r+1
if(!(q<4104))return A.a(B.w,q)
q=B.w[q]
p=r+2
if(!(p<4104))return A.a(B.w,p)
o.m(0,new A.m(q,B.w[p]),B.w[r])}}return o})
s($,"Li","eS",()=>A.t("[\\p{L}\\p{M}\\p{N}]+(?:['\u2019\u02bc\u200c\u0640][\\p{L}\\p{M}\\p{N}]+|[\u1fbd\u02bc])*",!0,!1,!0))
s($,"Le","yO",()=>{var r="grc",q="Ancient Greek",p="la",o="de",n="eng",m="en",l="CC-BY-NC-SA-3.0",k="CC-BY-SA-4.0",j=t.N
return A.d([A.cJ(21,new A.v6(),new A.v7(),!1),A.cJ(84,new A.v8(),new A.vj(),!1),A.cJ(58,new A.vn(),new A.vo(),!1),A.B5(5,"tbesg","Brief lexicon of biblical Greek","Translators Brief lexicon of Extended Strongs for Greek, based on Abbott-Smith",r,"TBESG - Translators Brief lexicon of Extended Strongs for Greek - STEPBible.org CC BY.txt"),A.cJ(5,new A.vp(),new A.vq(),!1),A.B5(24,"lsj","Greek-English Lexicon (Liddell, Scott, Jones)","Translators Formatted full LSJ Bible lexicon: the full articles for biblical words",r,"TFLSJ  0-5624 - Translators Formatted full LSJ Bible lexicon - STEPBible.org CC BY.txt"),A.Bb(17,"ubs-greek","UBS Dictionary of the Greek New Testament","Meanings and semantic domains after Louw and Nida, with every place",r,"UBS Dictionary of New Testament Greek, \xa9 United Bible Societies, 2023. Adapted from Semantic Dictionary of Biblical Greek, \xa9 United Bible Societies 2018-2023, which is adapted from Greek-English Lexicon of the New Testament: Based on Semantic Domains, eds. J. P. Louw, Eugene Albert Nida, \xa9 United Bible Societies 1988, 1989. CC BY-SA 4.0","greek/JSON/UBSGreekNTDic-v1.1-en.JSON","greek/JSON/UBSGreekNTDicLexicalDomains-v1.1-en.JSON"),A.Bb(26,"ubs-hebrew","UBS Dictionary of Biblical Hebrew","Meanings and semantic domains, with every place","hbo","UBS Dictionary of Biblical Hebrew \xa9 United Bible Societies, 2026. Adapted from Semantic Dictionary of Biblical Hebrew \xa9 2000-2026 United Bible Societies. CC BY-SA 4.0","hebrew/JSON/UBSHebrewDic-v0.9.4-en.JSON","hebrew/JSON/UBSHebrewDicLexicalDomains-v0.9.4-en.JSON"),A.c6(5,"wikt-grc",r,q,!1),A.c6(1,"wikt-grc-de",r,q,!0),A.c6(9,"wikt-la",p,"Latin",!1),A.c6(3,"wikt-la-de",p,"Latin",!0),A.c6(3,"wikt-he","he","Hebrew",!1),A.c6(1,"wikt-arc","arc","Aramaic",!1),A.c6(1,"wikt-syc","syc","Classical Syriac",!1),A.c6(5,"wikt-ar","ar","Arabic",!1),A.c6(3,"wikt-fa","fa","Persian",!1),A.c6(2,"wikt-ota","ota","Ottoman Turkish",!1),A.c6(1,"wikt-cop","cop","Coptic",!1),A.c6(1,"wikt-gmh","gmh","Middle High German",!1),A.c6(1,"wikt-goh","goh","Old High German",!1),A.c6(34,"wikt-de",o,"German",!0),A.z6(16,new A.vr()),A.z6(19,new A.vs()),A.cJ(22,new A.vt(),new A.v9(),!1),A.cJ(28,new A.va(),new A.vb(),!1),A.cJ(7,new A.vc(),new A.vd(),!1),A.cJ(1,new A.ve(),new A.vf(),!1),A.cJ(86,new A.vg(),new A.vh(),!0),A.cE("luther","deu1912","Lutherbibel","Revision von 1912, mit den Nummern von Strong",o,n,!0),A.cE("elberfelder","deuelo","Elberfelder Bibel","Unrevidierte Fassung",o,n,!1),A.cE("kautzsch","deutkw","Textbibel","E. Kautzsch (Altes Testament), C. Weizs\xe4cker (Neues Testament)",o,null,!1),A.cE("kjv","eng-kjv","King James Version","With Apocrypha and Strong\u2019s numbers",m,n,!0),A.cE("ylt","engylt","Young\u2019s Literal Translation",null,m,n,!1),A.cE("douay","engDRA","Douay-Rheims Bible","Challoner revision",m,"vul",!1),A.cE("vulgata","latVUC","Biblia Sacra Vulgata","Clementina",p,"vul",!1),A.cE("brenton","eng-Brenton","The Septuagint in English","L. C. L. Brenton",m,"original;EXO,JOS,1SA,1KI,EZR,PSA,PRO,ISA,JER,ESG,DAG=lxx;JDT,1ES,LJE,TOB,WIS=eng",!1),A.cE("segond","fraLSG","La Sainte Bible","Louis Segond, 1910","fr","eng;PSA,HOS,LEV,SNG,NAM,2CO,ISA,MIC,JON,EZK,EXO,ECC,ACT=original;1SA,1KI=vul",!1),A.cE("reina-valera","spaRV1909","La Santa Biblia","Reina-Valera 1909, con los n\xfameros de Strong","es",n,!0),A.cE("vandyck","arb-vd","\u0627\u0644\u0643\u062a\u0627\u0628 \u0627\u0644\u0645\u0642\u062f\u0633","Smith and Van Dyck","ar",n,!1),A.cE("persian-bible","pesOPV","\u06a9\u062a\u0627\u0628 \u0645\u0642\u062f\u0633","Old Persian Version","fa",n,!1),A.cJ(2,new A.vi(),new A.vk(),!1),A.mv("latin-forms","Latin word forms",p,58,l,A.ay(["Latin-ITTB","la_ittb","Latin-PROIEL","la_proiel"],j,j)),A.mv("greek-forms","Greek word forms",r,36,l,A.ay(["Ancient_Greek-PROIEL","grc_proiel","Ancient_Greek-Perseus","grc_perseus"],j,j)),A.mv("arabic-forms","Arabic word forms","ar",41,l,A.ay(["Arabic-PADT","ar_padt"],j,j)),A.mv("persian-forms","Persian word forms","fa",13,k,A.ay(["Persian-Seraji","fa_seraji"],j,j)),A.mv("german-forms","German word forms",o,20,k,A.ay(["German-GSD","de_gsd"],j,j)),A.AP("pickthall","en-pickthall","The Meaning of the Glorious Koran","Marmaduke Pickthall"),A.AP("rodwell","en-rodwell","The Koran","J. M. Rodwell"),A.cJ(2,new A.vl(),new A.vm(),!1)],A.ap("p<bL>"))})
s($,"KQ","CD",()=>A.t("^(mte?|ms|s|sp|qa)\\d?$",!0,!1,!1))
s($,"KD","Cv",()=>A.t("^(ide|h|toc|toca|rem|sts|usfm|cl|cp|cd|ip|is|iot|io|imt|im|ie|iex|ib)\\d?$",!0,!1,!1))
s($,"L_","CJ",()=>A.t("^(r|mr|sr)$",!0,!1,!1))
s($,"Ky","Cr",()=>A.t("\\\\(\\+?)([a-z]+-?[a-z]*\\d*)(\\*| ?)",!0,!1,!1))
s($,"Kz","x6",()=>A.t("^(p|m|po|pr|cls|pmo|pm|pmc|pmr|pi|mi|nb|pc|ph|b|q|qr|qc|qm|qd|li|lh|lf|lim|tr|tc|th)\\d?$",!0,!1,!1))
s($,"Kc","C9",()=>A.t("[^\\s\\p{L}\\p{M}\\p{N}]",!0,!1,!0))
s($,"Kb","yB",()=>A.t("[.;:?!\xb7\u2026\u05c3]",!0,!1,!1))
s($,"KO","yG",()=>new A.ux().$0())
s($,"K1","C3",()=>A.t("^[.:;!?\u05c3]+$",!0,!1,!1))
s($,"K_","yA",()=>A.t("\\p{L}",!0,!1,!0))
s($,"JZ","x4",()=>{var r,q,p,o=A.w(t.N,t.S)
for(r=A.DM(B.el,t.a).gu(0);r.k();){q=r.gn()
p=q.a
for(q=J.x(q.b);q.k();)o.m(0,q.gn(),p)}return o})
s($,"K0","C2",()=>{var r=$.x4().gae().aF(0)
B.a.ah(r,new A.nk())
return r})
s($,"K4","C6",()=>new A.nY().$0())
s($,"KN","CC",()=>new A.uu().$0())
s($,"Kr","Co",()=>A.t("\\p{Mn}",!0,!1,!0))
s($,"Kp","Cm",()=>A.t("\\p{M}",!0,!1,!0))
s($,"Kq","Cn",()=>A.t("[\\x00\\uFFFD]|(?![\\t\\n\\r])\\p{C}",!0,!1,!0))
s($,"JT","C_",()=>A.t("^[\\w!#%&'*+\\-.^`|~]+$",!0,!1,!1))
s($,"L0","CK",()=>A.AG(!1))
s($,"L1","CL",()=>A.AG(!0))
s($,"Ld","yN",()=>A.t("[&<\\u0001-\\u0008\\u000b\\u000c\\u000e-\\u001f\\u007f-\\u0084\\u0086-\\u009f]|]]>",!0,!1,!1))
s($,"L6","CP",()=>A.t("['&<\\n\\r\\t\\u0001-\\u0008\\u000b\\u000c\\u000e-\\u001f\\u007f-\\u0084\\u0086-\\u009f]",!0,!1,!1))
s($,"KM","CB",()=>A.t('["&<\\n\\r\\t\\u0001-\\u0008\\u000b\\u000c\\u000e-\\u001f\\u007f-\\u0084\\u0086-\\u009f]',!0,!1,!1))
s($,"KW","yJ",()=>A.BH(":A-Z_a-z\xc0-\xd6\xd8-\xf6\xf8-\u02ff\u0370-\u037d\u037f-\u1fff\u200c-\u200d\u2070-\u218f\u2c00-\u2fef\u3001-\ud7ff\uf900-\ufdcf\ufdf0-\ufffd\ud800\udc00-\udb7f\udfff",!1,null,!0))
s($,"KV","yI",()=>A.BH(":A-Z_a-z\xc0-\xd6\xd8-\xf6\xf8-\u02ff\u0370-\u037d\u037f-\u1fff\u200c-\u200d\u2070-\u218f\u2c00-\u2fef\u3001-\ud7ff\uf900-\ufdcf\ufdf0-\ufffd\ud800\udc00-\udb7f\udfff-.0-9\xb7\u0300-\u036f\u203f-\u2040",!1,null,!0))
s($,"KE","yE",()=>new A.ub().$0())
s($,"Lg","CR",()=>new A.kR(new A.vU(),5,A.w(t.hS,A.ap("v<ao>")),A.ap("kR<dR,v<ao>>")))})();(function nativeSupport(){!function(){var s=function(a){var m={}
m[a]=1
return Object.keys(hunkHelpers.convertToFastObject(m))[0]}
v.getIsolateTag=function(a){return s("___dart_"+a+v.isolateTag)}
var r="___dart_isolate_tags_"
var q=Object[r]||(Object[r]=Object.create(null))
var p="_ZxYxX"
for(var o=0;;o++){var n=s(p+"_"+o+"_")
if(!(n in q)){q[n]=1
v.isolateTag=n
break}}v.dispatchPropertyName=v.getIsolateTag("dispatch_record")}()
hunkHelpers.setOrUpdateInterceptorsByTag({SharedArrayBuffer:A.dI,ArrayBuffer:A.fe,ArrayBufferView:A.hB,DataView:A.ka,Float32Array:A.hy,Float64Array:A.hz,Int16Array:A.kb,Int32Array:A.hA,Int8Array:A.kc,Uint16Array:A.hC,Uint32Array:A.hD,Uint8ClampedArray:A.hE,CanvasPixelArray:A.hE,Uint8Array:A.dK})
hunkHelpers.setOrUpdateLeafTags({SharedArrayBuffer:true,ArrayBuffer:true,ArrayBufferView:false,DataView:true,Float32Array:true,Float64Array:true,Int16Array:true,Int32Array:true,Int8Array:true,Uint16Array:true,Uint32Array:true,Uint8ClampedArray:true,CanvasPixelArray:true,Uint8Array:false})
A.bs.$nativeSuperclassTag="ArrayBufferView"
A.iz.$nativeSuperclassTag="ArrayBufferView"
A.iA.$nativeSuperclassTag="ArrayBufferView"
A.dJ.$nativeSuperclassTag="ArrayBufferView"
A.iB.$nativeSuperclassTag="ArrayBufferView"
A.iC.$nativeSuperclassTag="ArrayBufferView"
A.bX.$nativeSuperclassTag="ArrayBufferView"})()
Function.prototype.$2=function(a,b){return this(a,b)}
Function.prototype.$0=function(){return this()}
Function.prototype.$1=function(a){return this(a)}
Function.prototype.$3=function(a,b,c){return this(a,b,c)}
Function.prototype.$4=function(a,b,c,d){return this(a,b,c,d)}
Function.prototype.$1$4=function(a,b,c,d){return this(a,b,c,d)}
Function.prototype.$2$5=function(a,b,c,d,e){return this(a,b,c,d,e)}
Function.prototype.$3$6=function(a,b,c,d,e,f){return this(a,b,c,d,e,f)}
Function.prototype.$5=function(a,b,c,d,e){return this(a,b,c,d,e)}
Function.prototype.$1$1=function(a){return this(a)}
Function.prototype.$2$1=function(a){return this(a)}
Function.prototype.$1$0=function(){return this()}
Function.prototype.$1$2=function(a,b){return this(a,b)}
Function.prototype.$2$0=function(){return this()}
Function.prototype.$8=function(a,b,c,d,e,f,g,h){return this(a,b,c,d,e,f,g,h)}
convertAllToFastObject(w)
convertToFastObject($);(function(a){if(typeof document==="undefined"){a(null)
return}if(typeof document.currentScript!="undefined"){a(document.currentScript)
return}var s=document.scripts
function onLoad(b){for(var q=0;q<s.length;++q){s[q].removeEventListener("load",onLoad,false)}a(b.target)}for(var r=0;r<s.length;++r){s[r].addEventListener("load",onLoad,false)}})(function(a){v.currentScript=a
var s=A.yu
if(typeof dartMainRunner==="function"){dartMainRunner(s,[])}else{s([])}})})()