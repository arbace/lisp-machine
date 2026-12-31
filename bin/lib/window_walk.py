"""The window in which the kernel may touch a program's memory (stac to clac), in one object: each path walked twice.
PLAIN: every branch both ways, as objtool does. FACTS: a branch goes only where the values the path itself has written down let it;
KINDS says which of them may be used: thread (a constant asked by the next thing done), goto and const (constants, however far back),
sym (the same value asked again). What is not known goes both ways: a fault's handler may write any register, a call the memory made on
the stack; a place the compiler keeps a value in, off %rbp, is written by nothing else (no function here takes such an address: NOTE).
usage: window_walk.py OBJECT NAME   prints MODE, NAME, function, sentence, place; bin/window-check uses it"""
import re,sys,subprocess,struct,collections
obj=sys.argv[1]; name=sys.argv[2]
run=lambda *a: subprocess.run(['objdump',*a,obj],capture_output=True,text=True).stdout
CAP=int(sys.argv[3]) if len(sys.argv)>3 else 600000
# -- the code: (sec,off) -> (len, mnem, ops, reloc)
ins={}; order={}; funcs={}; sec=None; last=None
for l in run('-dr','-w').splitlines():
    m=re.match(r'Disassembly of section (.*):$',l)
    if m: sec=m[1]; last=None; continue
    m=re.match(r'\s*([0-9a-f]+):\t([0-9a-f ]+?)\s*(?:\t(.*))?$',l)
    if not m: continue
    off=int(m[1],16); n=len(m[2].split()); t=(m[3] or '').split('\t'); body=t[0].strip(); rel=[' '.join(x.strip() for x in t[1:] if x.strip())]; rel=rel if 'R_X86' in rel[0] else []
    mm=re.match(r'((?:notrack |lock |rep |repz |repnz |cs |ds |bnd |data16 )*)(\S+)\s*(.*)$',body)
    if not mm: continue
    pre,mn,ops=mm.groups(); ops=re.sub(r'\s*#.*$','',ops); ins[(sec,off)]=(n,mn,ops.strip(),rel,pre)
syms=[]
for l in run('-t').splitlines():
    m=re.match(r'([0-9a-f]+) (.{7}) (\S+)\t([0-9a-f]+)\s+(?:\.hidden )?(.*)$',l)
    if m: syms.append((m[3],int(m[1],16),int(m[4],16),m[2],m[5]))
start={(s,o):n for s,o,z,f,n in syms if 'F' in f and z}
size={(s,o):z for s,o,z,f,n in syms if 'F' in f and z}
OWN={}
import bisect
BY=collections.defaultdict(list)
for (a_,b_),z_ in size.items(): BY[a_].append((b_,z_))
for a_ in BY: BY[a_].sort()
def find(s,o):
    l=BY.get(s,[]); i=bisect.bisect_right(l,(o,1<<60))-1
    return (s,l[i][0]) if i>=0 and l[i][0]<=o<l[i][0]+l[i][1] else None
NAMED={}
for t in syms:
    if t[0]!='*UND*': NAMED.setdefault(t[4],t)
SECS={k[0] for k in ins}
def owner(s,o):
    if (s,o) not in OWN: OWN[(s,o)]=find(s,o)
    return OWN[(s,o)]
def place(e):                       # objdump's name of a reloc's target: SYM+0xN or SYM-0xN
    m=re.match(r'(.*?)([+-]0x[0-9a-f]+)?$',e); a=int(m[2],16) if m[2] else 0; s=m[1]
    if s in SECS: return (s,a)
    if s in NAMED: return (NAMED[s][0],NAMED[s][1]+a)
    return (None,s)
def relocs(sec):
    r={}; on=False
    for l in run('-r','-j',sec).splitlines():
        m=re.match(r'([0-9a-f]+) (R_\S+)\s+(\S+)',l)
        if m: r[int(m[1],16)]=(m[2],m[3])
    return r
def data(sec):
    b=b''
    for l in run('-s','-j',sec).splitlines():
        m=re.match(r' [0-9a-f]+ ((?:[0-9a-f]{2,8} ){1,4})',l)
        if m: b+=bytes.fromhex(m[1].replace(' ',''))
    return b
alts=collections.defaultdict(list); d=data('.altinstructions'); r=relocs('.altinstructions')
for p in range(0,len(d)-13,14):
    a,b=place(r[p][1]),place(r[p+4][1]); il,rl=d[p+12],d[p+13]; alts[a].append((b,il,rl))
ext={}; r=relocs('__ex_table')
for p in range(0,max(r,default=-1)+1,12):
    if p in r and p+4 in r: ext[place(r[p][1])]=place(r[p+4][1])
lab={}; r=relocs('__jump_table')
for p in range(0,max(r,default=-1)+1,16):
    if p in r and p+4 in r: lab[place(r[p][1])]=place(r[p+4][1])
SAFE=re.compile(r'^(__(kasan|kcsan|asan|tsan|msan|ubsan|sanitizer)\w*|kasan_\w*|kcsan_\w*|kmsan_(copy_to_user|disable_current|enable_current|report|unpoison_entry_regs|unpoison_memory)|__stack_chk_fail|copy_mc_\w*|copy_to_nontemporal|csum_partial_copy_generic|ftrace_likely_update|rep_(movs|stos)_alternative)$')
def sym(rel):
    return re.sub(r'[+-]0x[0-9a-f]+$','',rel[0].split()[-1]) if rel else None
R={}
for i,(q,d_,w,b) in enumerate([('rax','eax','ax','al'),('rbx','ebx','bx','bl'),('rcx','ecx','cx','cl'),('rdx','edx','dx','dl'),('rsi','esi','si','sil'),('rdi','edi','di','dil'),('rbp','ebp','bp','bpl'),('rsp','esp','sp','spl')]+[('r%d'%n,'r%dd'%n,'r%dw'%n,'r%db'%n) for n in range(8,16)]):
    R[q]=(q,64);R[d_]=(q,32);R[w]=(q,16);R[b]=(q,8)
def split(o):
    r=[];d=0;c=''
    for ch in o:
        if ch=='(':d+=1
        if ch==')':d-=1
        if ch==',' and d==0:r.append(c);c=''
        else:c+=ch
    if c:r.append(c)
    return r
import os
KINDS=os.environ.get('KINDS','goto,const,sym').split(','); FROM=dict((x.split(':')[0],int(x.split(':')[1],16)) for x in os.environ.get('FROM','').split(',') if x)      # begin there, with nothing known
U=None
SEEN=set()
def mask(v,w): return v&((1<<w)-1)
def sgn(v,w): v=mask(v,w); return v-(1<<w) if v>>(w-1) else v
CALLED=('rax','rcx','rdx','rsi','rdi','r8','r9','r10','r11')
class St:
    __slots__=('open','e','f','k')
    def __init__(s,o,e,f,k): s.open=o;s.e=e;s.f=f;s.k=k      # e: place -> value; f: flags; k: facts, symbol -> zero?
    def copy(s): return St(s.open,dict(s.e),s.f,dict(s.k))
    def key(s): return (s.open,frozenset(s.e.items()),s.f,frozenset(s.k.items()))
def loc(st,o):
    m=re.match(r'^(-?0x[0-9a-f]+|-?\d+)?\(%(\w+)\)$',o)
    if not m: return None
    d=int(m[1],0) if m[1] else 0
    if m[2]=='rbp': return ('s',d)
    v=st.e.get(m[2])
    if v and v[0]=='p': return ('a',v[2],v[1]+d)
    return None
def get(st,o,w):
    if o[0]=='?': return U
    if o[0]=='$':
        try: return ('c',mask(int(o[1:],0),w))
        except ValueError: return U
    if o[0]=='%':
        q=R.get(o[1:]); v=st.e.get(q[0]) if q else U
    else:
        l=loc(st,o); v=st.e.get(l) if l else U
        if v:
            v,had=v
            if w>had: return U                              # more is read than was written
    if v and v[0]=='c': return ('c',mask(v[1],w))
    if v and v[0]=='b': return ('c',v[1]) if w==8 else U    # setcc: the rest of the register is not known
    if v and v[0]=='v' and w<v[2]: return U                 # less is read than what the fact is about
    if v and v[0] in 'pq' and w!=64: return U
    return v
def kill(st,what):
    for x in [x for x in st.e if isinstance(x,tuple) and x[0]==what]: del st.e[x]
def drop(st,s):                     # a symbol defined again: its old copies and facts are of another value
    for x in [x for x,v in st.e.items() if (v[0] if isinstance(x,tuple) else v)[:2]==('v',s)]: del st.e[x]
    st.k.pop(s,None)
def put(st,o,v,w):
    if o[0]=='%':
        q=R.get(o[1:])
        if not q: return
        if w<32: v=U
        if v is U: st.e.pop(q[0],None)
        else: st.e[q[0]]=v
    else:
        l=loc(st,o)
        if l is None:
            if not re.match(r'^-?\w*\(%rbp',o): kill(st,'a')
            return
        for x in [x for x in st.e if isinstance(x,tuple) and x[:-1]==l[:-1] and x!=l and abs(x[-1]-l[-1])<8]: del st.e[x]
        if v is U: st.e.pop(l,None)
        else: st.e[l]=(v,w)
W={'b':8,'w':16,'l':32,'q':64}
def width(mn,ops):
    for o in reversed(ops):
        if o[0]=='%' and o[1:] in R: return R[o[1:]][1]
    return W.get(mn[-1],64)
EXT=set(ext.values())
at_=sorted(ins)
nx=lambda p:(p[0],p[1]+ins[p][0])
def threads(p):
    # what is written here is asked by the next thing done but for jumps, copies and widenings
    n,mn,ops,rel,_=ins[p]; slot=ops.split(',',1)[1]; q=nx(p); regs=set(); got=False
    for _ in range(12):
        a=ins.get(q)
        if not a or q in alts or q in lab: return False
        if a[1]=='jmp':
            m=re.match(r'([0-9a-f]+) <',a[2])
            if not m or a[3]: return False
            q=(q[0],int(m[1],16)); continue
        if a[1][0]=='j': return got
        o=split(a[2])
        if a[1].startswith('mov') and len(o)==2 and o[1][0]=='%' and (o[0]==slot or o[0][0]=='%' and R[o[0][1:]][0] in regs): regs.add(R[o[1][1:]][0])
        elif a[1].startswith(('test','cmp')) and any(x[0]=='%' and R[x[1:]][0] in regs for x in o): got=True
        elif a[1].startswith('set') and got: regs.add(R[o[0][1:]][0]); got=False
        elif not(a[1]=='mov' and o[0][0]=='$'): return False
        q=nx(q)
    return False
def kind(at):
    if 'thread' in KINDS: return 'thread' if threads(at) else 'no'
    # 'goto': 0 or 1 written down for which way an `asm goto` went, to be asked by the next instruction
    if at in EXT: return 'goto'
    n=(at[0],at[1]+ins[at][0])
    if n in ins and ins[n][1]=='jmp' and (n[0],n[1]+ins[n][0]) in EXT: return 'goto'
    return 'const'
def step(st,at,mn,o):
    ops=split(o)
    if not ops: 
        if mn in('cltq','cqto','cltd','cwtl'):
            v=st.e.get('rax')
            if mn=='cltq' and v and v[0]=='c': st.e['rax']=('c',mask(sgn(v[1],32),64))
        return
    w=width(mn,ops)
    new=lambda n: (drop(st,at),('v',at,n))[1]
    if mn.startswith('cmp') or mn.startswith('test'):
        a,b=get(st,ops[0],w),get(st,ops[1],w); t=mn.startswith('test')
        if t and ops[0]==ops[1]: st.f=('z',a,w) if a else None
        elif a and b and a[0]==b[0]=='c': st.f=('t' if t else 'cmp',a[1],b[1],w)
        elif not t and a and a[0]=='c' and b and b[0]=='v': st.f=('eq',b,a[1],w)
        else: st.f=None
        return
    if re.match(r'set[a-z]+$',mn):
        c=cond(st,mn[3:]); put(st,ops[0],U,8)
        if c is not None and ops[0][0]=='%': st.e[R[ops[0][1:]][0]]=('b',int(c))      # (a movzbl follows, as our compiler writes it)
        return
    if mn in('mov','movl','movq','movb','movw','movabs') or re.match(r'mov[sz][bwl]?[lqw]?$',mn) or mn in('movslq','movsbq','movswq'):
        if len(ops)!=2: return
        if ops[0][0]=='$' and ops[1][0]!='%' and kind(at) not in KINDS: put(st,ops[1],U,w); return
        s=64
        if mn[:4] in('movs','movz'): s={'b':8,'w':16,'l':32}.get(mn[4],32)
        else: s=w
        if '%gs' in o or '%fs' in o: v=U
        else: v=get(st,ops[0],s)
        if v and v[0]=='c' and mn.startswith('movs'): v=('c',mask(sgn(v[1],s),w))
        if v is U and ops[1][0]=='%' and w>=32: v=new(s)
        if v is U and ops[0][0]!='$' and ops[1][0]!='%': v=U
        if v is not U and v[0]=='p' and s!=64: v=U
        # a fresh load leaves its symbol at its place too
        if v is not U and v[0]=='v' and ops[0][0]!='%':
            l=loc(st,ops[0])
            if l and l not in st.e: st.e[l]=(v,s)
        put(st,ops[1],v,w if ops[1][0]=='%' else w); return
    if mn=='lea':
        m=re.match(r'^(-?0x[0-9a-f]+)?\(%(\w+)\)$',ops[0]); v=U
        if m and m[2]=='rsp' and m[1]=='0xf': v=('q',0,at)
        elif m and st.e.get(m[2]) and st.e[m[2]][0]=='p': v=('p',st.e[m[2]][1]+int(m[1] or '0',16),st.e[m[2]][2])
        put(st,ops[1],v if v else new(64),64); return
    if len(ops)==2 and re.match(r'(add|sub|and|or|xor|shl|shr|sar|imul)[bwlq]?$',mn):
        op=re.match(r'(add|sub|and|or|xor|shl|shr|sar|imul)',mn)[1]
        if op=='xor' and ops[0]==ops[1]: put(st,ops[1],('c',0),64); st.f=('t',0,0,w); return
        a,b=get(st,ops[0],w),get(st,ops[1],w); v=U
        if a and b and a[0]=='c' and b[0]=='c' and op!='imul':
            x,y=b[1],a[1]
            v=('c',mask({'add':x+y,'sub':x-y,'and':x&y,'or':x|y,'xor':x^y,'shl':x<<(y&63),'shr':x>>(y&63),'sar':sgn(x,w)>>(y&63)}[op],w))
            if op in('add','sub') and not -4<=sgn(v[1],w)<=4: v=U     # a counter is not counted out
        elif a and b and a[0]=='c' and b[0] in 'pq':
            s=sgn(a[1],64)
            if op=='add' and b[0]=='p': v=('p',b[1]+s,b[2])
            elif op=='sub' and b[0]=='p': v=('p',b[1]-s,b[2])
            elif op=='and' and s==-16 and b[0]=='q': v=('p',0,b[2])
        elif op=='and' and a and a[0]=='c' and a[1]==0: v=('c',0)
        st.f=('z',v,w) if v and v[0]=='c' else None
        if v is U and ops[1][0]=='%' and w>=32: v=new(w); st.f=('z',v,w)
        put(st,ops[1],v,w); return
    st.f=None if mn[:3] in('inc','dec','neg','not','mul','div','bts','btr','xad') or mn in('bt','btl','btq') else st.f
    for x in ops:                   # anything else: what it may write is not known
        if x[0]=='%' and R.get(x[1:]): st.e.pop(R[x[1:]][0],None)
        elif x[0]!='$': put(st,x,U,w)
    if mn[:4] in('cmpx','div','idiv','mul','rdts','cpui','xadd'): 
        for q in('rax','rdx','rcx','rbx'): st.e.pop(q,None)
    if mn.startswith(('div','idiv','mul','cmpxchg','xchg')):
        st.f=None
        for q in('rax','rdx'): st.e.pop(q,None)
def cond(st,c):
    f=st.f
    if not f: return None
    if f[0]=='z':
        v=f[1]
        if v[0]=='c': f=('t',v[1],v[1],f[2])
        elif v[0]=='v':
            z=st.k.get(v[1])
            if z is None: return None
            if c in('e','z'): return z==0
            if c in('ne','nz'): return z!=0
            return None
        else: return {'e':False,'z':False,'ne':True,'nz':True}.get(c)
    if f[0]=='eq':
        z=st.k.get(f[1][1])
        if f[2]==0 and z is not None: return {'e':z==0,'ne':z!=0}.get(c)
        return None
    if f[0]=='t':
        a=f[1]&f[2]; w=f[3]; s=sgn(a,w)
        return {'e':a==0,'z':a==0,'ne':a!=0,'nz':a!=0,'s':s<0,'ns':s>=0,'l':s<0,'ge':s>=0,'le':s<=0,'g':s>0,'a':a!=0,'be':a==0,'b':False,'ae':True}.get(c)
    a,b,w=f[2],f[1],f[3]; sa,sb=sgn(a,w),sgn(b,w); a,b=mask(a,w),mask(b,w)
    return {'e':a==b,'z':a==b,'ne':a!=b,'nz':a!=b,'l':sa<sb,'ge':sa>=sb,'le':sa<=sb,'g':sa>sb,'a':a>b,'be':a<=b,'b':a<b,'ae':a>=b,'s':sgn(a-b,w)<0,'ns':sgn(a-b,w)>=0}.get(c)
def learn(st,c,taken):
    if 'sym' not in KINDS: return
    f=st.f
    if f and (f[0]=='z' or f[0]=='eq' and f[2]==0) and f[1][0]=='v' and c in('e','z','ne','nz'):
        st.k[f[1][1]]=0 if (c in('e','z'))==taken else 1
def walk(fn,facts,found,trail=None):
    s0,o0=fn; todo=[(s0,FROM.get(start[fn],o0) if facts else o0,St(fits(start[fn]),{},None,{}),None)]; seen=set(); n=0
    while todo:
        s,o,st,blk=todo.pop()
        while True:
            if blk and o>=blk[2]: s,o,blk=blk[0],blk[1],None
            if (s,o) not in ins: break
            if s==s0 and owner(s,o)!=fn: break
            if not facts: st=St(st.open,{},None,{})
            k=(s,o,st.key(),blk)
            if k in seen: break
            seen.add(k); n+=1
            if n>CAP: return False
            ln,mn,ops,rel,pre=ins[(s,o)]; say=lambda w: found.add((s,o,w)); nxt=o+ln
            if (s,o) in ext: todo.append((*ext[(s,o)],forget(st),None))
            A=alts.get((s,o),[]); whole=False
            for (b,il,rl) in A:
                if rl==0: todo.append((s,o+il,st.copy(),None))
                else: todo.append((*b,st.copy(),(s,o+il,b[1]+rl)))
                x=[ins[(b[0],y)] for y in [b[1]] if (b[0],y) in ins]
                if x and x[0][1] in('stac','clac') or False: whole=True
            if whole: break
            if (s,o) in lab: todo.append((*lab[(s,o)],st.copy(),None)); 
            if (s,o) in lab and mn=='jmp': o=nxt; continue
            if mn in('stac','clac'): SEEN.add((s,o,mn))
            if mn=='stac':
                if st.open: say('opened when open')
                st.open=True; o=nxt; continue
            if mn=='clac':
                if not st.open: say('closed when closed')
                st.open=False; o=nxt; continue
            if mn in('ret','retq') or mn=='jmp' and sym(rel)=='__x86_return_thunk':
                if st.open and not fits(start[fn]): say('left open at a return')
                break
            m=re.match(r'^([0-9a-f]+) <',ops)
            if mn=='jmp' or mn[0]=='j':
                if ops.startswith('*'): break
                to=(s,int(m[1],16)) if m and not rel else place(rel[0].split()[-1]) if rel else None
                if rel and to and to[0]: to=(to[0],to[1]+4)
                out=to is None or to[0] is None or (to[0]==s0 and owner(*to)!=fn)
                c=None if mn=='jmp' else mn[1:]
                v=True if c is None else cond(st,c) if facts else None
                if v is not False:
                    if out:
                        if st.open: say('a call while open: '+str(sym(rel) or start.get(to)))
                    else:
                        t=st.copy(); 
                        if c and v is None: learn(t,c,True)
                        todo.append((*to,t,blk if blk and to[0]==blk_sec(blk,s) and blk_in(blk,to) else None))
                if v is True: break
                if c and v is None: learn(st,c,False)
                o=nxt; continue
            if mn in('call','callq'):
                to=(s,int(m[1],16)) if m and not rel else None
                nm=sym(rel) if rel else start.get(to)
                if rel and nm in('.text','.noinstr.text'):
                    p=place(rel[0].split()[-1]); nm=start.get((p[0],p[1]+4))
                if ops.startswith('*'): nm='{dynamic}'
                if nm and nm.startswith('__x86_indirect'): nm='{dynamic}'
                if st.open and not fits(nm or ''): say('a call while open: %s'%nm)
                if nm in NORET: break
                for q in CALLED: st.e.pop(q,None)
                kill(st,'a'); st.f=None; drop(st,(s,o)); o=nxt; continue
            if mn in('ud2','hlt','int3'): break
            if facts: step(st,(s,o),mn,re.sub(r'\$0x0','?',ops) if rel else ops); prune(st,LIVE.get((s,nxt)))
            o=nxt
    return True
def forget(st):                      # the handler of a fault may write a register
    t=st.copy(); t.e={x:v for x,v in t.e.items() if isinstance(x,tuple)}; t.f=None; return t
def blk_sec(b,s): return s
def blk_in(b,to): return to[1]<b[2]
NORET={'__stack_chk_fail','do_exit','panic','make_task_dead','__noreturn'}
def fits(n): return bool(SAFE.match(n))
def deps(o):
    r=set()
    if o[0]=='%' and R.get(o[1:]): r.add(R[o[1:]][0])
    elif o[0] not in '$?':
        m=re.match(r'^(-?0x[0-9a-f]+|-?\d+)?\(%rbp\)$',o)
        if m: r.add(('s',int(m[1] or '0',0)))
        else: r|={R[x][0] for x in re.findall(r'%(\w+)',o) if x in R}
    return r
def prune(st,live):
    if live is None: return
    for x in [x for x in st.e if (x if isinstance(x,str) else x if x[0]=='s' else None) is not None and x not in live]: del st.e[x]
    has={(v[0] if isinstance(x,tuple) else v)[1] for x,v in st.e.items() if (v[0] if isinstance(x,tuple) else v)[0]=='v'}
    if st.f and st.f[0] in('z','eq') and st.f[1][0]=='v': has.add(st.f[1][1])
    for x in [x for x in st.k if x not in has]: del st.k[x]
def lives(fn):
    # what a later question may depend on, backwards; a place in the area made on the stack is always kept
    pts=[p for p in ins if p[0]==fn[0] and fn[1]<=p[1]<fn[1]+size[fn]]; succ={}
    for p in list(pts):
        for (b,il,rl) in alts.get(p,[]):
            x=b[1]
            while x<b[1]+rl and (b[0],x) in ins: pts.append((b[0],x)); n=ins[(b[0],x)][0]; succ.setdefault((b[0],x),set()).add((b[0],x+n) if x+n<b[1]+rl else (p[0],p[1]+il)); x+=n
    asks=set()
    for p in pts:
        n,mn,ops,rel,_=ins[p]; t=succ.setdefault(p,set())
        if mn not in('jmp','ret','retq','ud2') and not (t): t.add((p[0],p[1]+n))
        elif p in lab: t.add((p[0],p[1]+n))
        if mn[0]=='j':
            m=re.match(r'^([0-9a-f]+) <',ops)
            if m and not rel: t.add((p[0],int(m[1],16)))
            elif rel:
                x=place(rel[0].split()[-1])
                if x[0]: t.add((x[0],x[1]+4))
        for x in alts.get(p,[]): t.add(x[0] if x[2] else (p[0],p[1]+x[1]))
        if p in ext: t.add(ext[p])
        if p in lab: t.add(lab[p])
    for p in pts:
        if any(q in ins and (ins[q][1].startswith('set') or ins[q][1][0]=='j' and ins[q][1]!='jmp') for q in succ[p]): asks.add(p)
    live={p:set() for p in pts}; pre=collections.defaultdict(set)
    for p,t in succ.items():
        for q in t: pre[q].add(p)
    todo=list(pts); inq=set(todo)
    while todo:
        p=todo.pop(); inq.discard(p); mn,ops=ins[p][1:3]; o=split(ops) if mn[0]!='j' and mn not in('call','callq') else []
        a=set().union(*[live.get(q,set()) for q in succ[p]]) if succ[p] else set()
        if mn.startswith(('cmp','test')) and len(o)==2: a|=deps(o[0])|deps(o[1])
        elif len(o)==2 and (mn.startswith('mov') or mn=='lea'):
            d=deps(o[1]) if o[1][0]=='%' or '(%rbp)' in o[1] else None
            if d is None: a|=deps(o[0])|deps(o[1])
            elif d&a: a=(a-d)|deps(o[0])
            elif mn=='lea' or '(' in o[0]: a=a-d
        elif len(o)==2 and (p in asks or deps(o[1])&a or '(' in o[1]): a|=deps(o[0])|deps(o[1])
        elif mn in('call','callq'): a=a-set(CALLED)
        if a!=live[p]:
            live[p]=a
            for q in pre[p]:
                if q not in inq and q in live: inq.add(q); todo.append(q)
    return live
LIVE={}; WARN=set()
if 'COUNT' in os.environ:
    c=collections.Counter(); by=collections.Counter()
    for p in at_:
        a=ins[p]
        if a[1]=='movq' and a[2].startswith('$') and a[2].endswith('(%rbp)') and not a[3]:
            c['a constant to a stack slot']+=1
            if threads(p): c['asked next']+=1; by[owner(*p)]+=1; c['its bytes']+=a[0]+(ins[nx(p)][0] if ins.get(nx(p),(0,''))[1]=='jmp' else 0)
    print(dict(c),len(by),'functions'); sys.exit()
for facts in(False,True):
    for fn in sorted(start,key=str):
        if fn[0] not in SECS: continue
        found=set()
        if facts and fn not in WARN: continue
        if facts:
            LIVE=lives(fn)
            if any(ins[p][1]=='lea' and '(%rbp)' in ins[p][2] for p in ins if p[0]==fn[0] and fn[1]<=p[1]<fn[1]+size[fn]): print('NOTE\t%s\t%s\taddress of a slot taken\t-'%(name,start[fn]))
        SEEN.clear(); ok=walk(fn,facts,found)
        if found and not facts: WARN.add(fn)
        if fn in WARN: print('%s\t%s\t%s\topens %d closes %d\t-'%('COVER-'+('FACTS' if facts else 'PLAIN'),name,start[fn],len({p for p in SEEN if p[2]=='stac'}),len({p for p in SEEN if p[2]=='clac'})))
        for s,o,w in sorted(found): print('%s\t%s\t%s\t%s\t%s+0x%x\t%s'%('FACTS' if facts else 'PLAIN',name,start[fn],w,s,o,'' ))
        if not ok: print('%s\t%s\t%s\tTOO MANY PATHS\t-'%('FACTS' if facts else 'PLAIN',name,start[fn]))
