import sys, re, string
sys.path.insert(0, __import__('os').path.dirname(__file__))
from lex import lex, KW

def tokens_with_lines(s):
    toks = lex(s)
    out = []
    pos = 0
    line = 1
    for k, v in toks:
        j = s.index(v, pos) if k != 'str' or True else 0
        line += s.count('\n', pos, j)
        out.append([k, v, line])
        line += v.count('\n')
        pos = j + len(v)
    return out

class P:
    def __init__(self, toks):
        self.t = toks + [['eof', '', 0]]
        self.i = 0
        self.scopes = []
        self.binding = {}
        self.nb = 0
        self.globals = set()
        self.decl_order = []
        self.locals = []
        self.compound = []

    def peek(self, o=0):
        return self.t[self.i + o]
    def isop(self, v, o=0):
        k = self.peek(o)
        return k[0] == 'op' and k[1] == v
    def iskw(self, v, o=0):
        k = self.peek(o)
        return k[0] == 'kw' and k[1] == v
    def take(self):
        tok = self.t[self.i]
        self.i += 1
        return tok
    def expect_op(self, v):
        if not self.isop(v):
            self.err('expected ' + v)
        self.i += 1
    def expect_kw(self, v):
        if not self.iskw(v):
            self.err('expected ' + v)
        self.i += 1
    def err(self, m):
        tok = self.peek()
        raise SystemExit(f'parse error line {tok[2]}: {m}, got {tok[1]!r}')
    def push(self):
        self.scopes.append({})
    def pop(self):
        self.scopes.pop()
    def declare(self, idx):
        name = self.t[idx][1]
        self.nb += 1
        b = self.nb
        self.scopes[-1][name] = b
        self.binding[idx] = b
        self.decl_order.append(b)
    def ref(self, idx):
        name = self.t[idx][1]
        for sc in reversed(self.scopes):
            if name in sc:
                if sc[name] is not None:
                    self.binding[idx] = sc[name]
                return
        self.globals.add(name)
    def name(self):
        if self.peek()[0] != 'name':
            self.err('expected name')
        self.i += 1
        return self.i - 1

    def chunk(self):
        self.push()
        self.block()
        if self.peek()[0] != 'eof':
            self.err('expected eof')
        self.pop()

    def block_end(self):
        k = self.peek()
        return k[0] == 'eof' or (k[0] == 'kw' and k[1] in ('end', 'else', 'elseif', 'until'))

    def block(self):
        while not self.block_end():
            if self.iskw('return'):
                self.i += 1
                if not self.block_end() and not self.isop(';'):
                    self.exprlist()
                if self.isop(';'):
                    self.i += 1
                continue
            self.statement()

    def scoped_block(self):
        self.push()
        self.block()
        self.pop()

    def statement(self):
        k, v, _ = self.peek()
        if k == 'op' and v == ';':
            self.i += 1
            return
        if k == 'kw':
            if v == 'local':
                self.i += 1
                if self.iskw('function'):
                    self.i += 1
                    n = self.name()
                    self.declare(n)
                    self.funcbody(False)
                    return
                start = self.i - 1
                names = [self.name()]
                while self.isop(','):
                    self.i += 1
                    names.append(self.name())
                spans = []
                if self.isop('='):
                    self.i += 1
                    spans = self.exprlist()
                for n in names:
                    self.declare(n)
                self.locals.append((id(self.scopes[-1]), start, self.i, names, spans))
                return
            if v == 'function':
                self.i += 1
                n = self.name()
                self.ref(n)
                method = False
                while self.isop('.') or self.isop(':'):
                    method = self.isop(':')
                    self.i += 1
                    self.name()
                self.funcbody(method)
                return
            if v == 'if':
                self.i += 1
                self.expr()
                self.expect_kw('then')
                self.scoped_block()
                while self.iskw('elseif'):
                    self.i += 1
                    self.expr()
                    self.expect_kw('then')
                    self.scoped_block()
                if self.iskw('else'):
                    self.i += 1
                    self.scoped_block()
                self.expect_kw('end')
                return
            if v == 'while':
                self.i += 1
                self.expr()
                self.expect_kw('do')
                self.scoped_block()
                self.expect_kw('end')
                return
            if v == 'do':
                self.i += 1
                self.scoped_block()
                self.expect_kw('end')
                return
            if v == 'for':
                self.i += 1
                names = [self.name()]
                if self.isop('='):
                    self.i += 1
                    self.exprlist()
                else:
                    while self.isop(','):
                        self.i += 1
                        names.append(self.name())
                    self.expect_kw('in')
                    self.exprlist()
                self.expect_kw('do')
                self.push()
                for n in names:
                    self.declare(n)
                self.block()
                self.pop()
                self.expect_kw('end')
                return
            if v == 'repeat':
                self.i += 1
                self.push()
                self.block()
                self.expect_kw('until')
                self.expr()
                self.pop()
                return
            if v in ('break', 'continue'):
                self.i += 1
                return
        stmt_start = self.i
        self.suffixed()
        if self.isop('=') or self.isop(','):
            while self.isop(','):
                self.i += 1
                self.suffixed()
            self.expect_op('=')
            self.exprlist()
        elif self.peek()[0] == 'op' and self.peek()[1] in ('+=', '-=', '*=', '/=', '%=', '^=', '..=', '//='):
            op = self.i
            self.i += 1
            self.expr()
            self.compound.append((stmt_start, op, self.i))

    def funcbody(self, method):
        self.push()
        if method:
            self.scopes[-1]['self'] = None
        self.expect_op('(')
        while not self.isop(')'):
            if self.isop('...'):
                self.i += 1
            else:
                self.declare(self.name())
            if self.isop(','):
                self.i += 1
        self.i += 1
        self.block()
        self.expect_kw('end')
        self.pop()

    def exprlist(self):
        spans = []
        a = self.i
        self.expr()
        spans.append((a, self.i))
        while self.isop(','):
            self.i += 1
            a = self.i
            self.expr()
            spans.append((a, self.i))
        return spans

    BIN = {'+', '-', '*', '/', '//', '%', '^', '..', '==', '~=', '<', '<=', '>', '>='}

    def expr(self):
        self.unary()
        while True:
            k, v, _ = self.peek()
            if (k == 'op' and v in self.BIN) or (k == 'kw' and v in ('and', 'or')):
                self.i += 1
                self.unary()
            else:
                return

    def unary(self):
        while (self.peek()[0] == 'op' and self.peek()[1] in ('-', '#')) or self.iskw('not'):
            self.i += 1
        self.simple()

    def simple(self):
        k, v, _ = self.peek()
        if k in ('num', 'str'):
            self.i += 1
            return
        if k == 'kw' and v in ('nil', 'true', 'false'):
            self.i += 1
            return
        if k == 'op' and v == '...':
            self.i += 1
            return
        if k == 'op' and v == '{':
            self.table()
            return
        if k == 'kw' and v == 'function':
            self.i += 1
            self.funcbody(False)
            return
        if k == 'kw' and v == 'if':
            self.i += 1
            self.expr()
            self.expect_kw('then')
            self.expr()
            while self.iskw('elseif'):
                self.i += 1
                self.expr()
                self.expect_kw('then')
                self.expr()
            self.expect_kw('else')
            self.expr()
            return
        self.suffixed()

    def suffixed(self):
        if self.isop('('):
            self.i += 1
            self.expr()
            self.expect_op(')')
        else:
            self.ref(self.name())
        while True:
            if self.isop('.'):
                self.i += 1
                self.name()
            elif self.isop('['):
                self.i += 1
                self.expr()
                self.expect_op(']')
            elif self.isop(':'):
                self.i += 1
                self.name()
                self.args()
            elif self.isop('(') or self.isop('{') or self.peek()[0] == 'str':
                self.args()
            else:
                return

    def args(self):
        if self.peek()[0] == 'str':
            self.i += 1
        elif self.isop('{'):
            self.table()
        else:
            self.expect_op('(')
            if not self.isop(')'):
                self.exprlist()
            self.expect_op(')')

    def table(self):
        self.expect_op('{')
        while not self.isop('}'):
            if self.isop('['):
                self.i += 1
                self.expr()
                self.expect_op(']')
                self.expect_op('=')
                self.expr()
            elif self.peek()[0] == 'name' and self.isop('=', 1):
                self.i += 2
                self.expr()
            else:
                self.expr()
            if self.isop(',') or self.isop(';'):
                self.i += 1
        self.i += 1


def short_names(avoid):
    first = string.ascii_letters + '_'
    rest = first + string.digits
    for c in first:
        if c not in avoid:
            yield c
    for a in first:
        for b in rest:
            n = a + b
            if n not in avoid and n not in KW:
                yield n
    for a in first:
        for b in rest:
            for c in rest:
                n = a + b + c
                if n not in avoid and n not in KW:
                    yield n


def merge_locals(toks, p):
    groups = []
    for rec in p.locals:
        scope, start, end, names, spans = rec
        if groups and groups[-1][-1][0] == scope and groups[-1][-1][2] == start:
            groups[-1].append(rec)
        else:
            groups.append([rec])
    dels, before = set(), {}
    n = 0
    for g in groups:
        cur = None
        for rec in g:
            scope, start, end, names, spans = rec
            if cur is not None and spans and cur['balanced']:
                refs = set(p.binding[i] for a, b in spans for i in range(a, b) if i in p.binding)
                if not (cur['decl'] & refs):
                    eq = spans[0][0] - 1
                    line = toks[eq][2]
                    before.setdefault(cur['eq'], []).extend([['op', ',', line]] + [list(toks[i]) for i in range(start + 1, eq)])
                    dels.update(range(start, eq + 1))
                    before.setdefault(spans[0][0], []).insert(0, ['op', ',', line])
                    cur['decl'] |= set(p.binding[i] for i in names)
                    cur['balanced'] = len(names) == len(spans)
                    n += 1
                    continue
            cur = None
            if spans:
                cur = {'eq': spans[0][0] - 1, 'decl': set(p.binding[i] for i in names), 'balanced': len(names) == len(spans)}
    out = []
    for i, t in enumerate(toks):
        out.extend(before.get(i, []))
        if i not in dels:
            out.append(t)
    return out, n


def render(toks, oneline=False):
    if oneline:
        toks = [[k, v, 0, 'nl' in t[3:], 'nb' in t[3:]] for t in toks for k, v in [t[:2]]]
    else:
        toks = [list(t[:3]) + [False, True] for t in toks]
    out = []
    prev = None
    prevline = None
    pk = None
    width = 0
    for k, v, line, nl, nb in toks:
        if oneline and not nb and width > 200 and (prev == ',' or prev == ';' or prev == '{') and k != 'op':
            nl = True
        if oneline and not nb and width > 200 and k == 'kw' and v in ('local', 'if', 'for', 'while', 'repeat', 'return', 'end', 'function', 'do', 'then', 'else', 'elseif'):
            nl = True
        if prev is not None:
            a, b = prev[-1], v[0]
            word = lambda ch: ch.isalnum() or ch == '_'
            need = (word(a) and word(b)) or (a == '-' and b == '-') or (pk == 'num' and b == '.') or (a == '.' and (k == 'num' or b == '.')) or (a == '[' and b in '[=') or (a in '=<>~' and b == '=')
            if nl or (not oneline and line != prevline):
                out.append('\n')
                width = 0
            elif need:
                out.append(' ')
        out.append(v)
        width += len(v) + 1
        pk = k
        prev = v
        prevline = line + v.count('\n')
    return ''.join(out)


def pack(main_src, module_src=None, require_pat=None, oneline=True):
    if module_src is not None:
        m = re.search(require_pat, main_src)
        if not m:
            raise SystemExit('require not found')
        main_src = main_src[:m.start()] + '(function()\n' + module_src + '\nend)()' + main_src[m.end():]
    toks = tokens_with_lines(main_src)
    p = P(toks)
    p.chunk()
    counts = {}
    for idx, b in p.binding.items():
        counts[b] = counts.get(b, 0) + 1
    avoid = set(p.globals) | KW
    for k, v, _ in toks:
        if k == 'name':
            pass
    order = sorted(counts, key=lambda b: -counts[b])
    gen = short_names(avoid)
    newname = {b: next(gen) for b in order}
    for idx, b in p.binding.items():
        toks[idx][1] = newname[b]
    for a, op, e in p.compound:
        for j in range(a + 1, e):
            toks[j].append('nb')
        toks[a].append('nl')
        if e < len(toks):
            toks[e].append('nl')
    toks, merged = merge_locals(toks, p)
    return render(toks, oneline), main_src


if __name__ == '__main__':
    main = open(sys.argv[1]).read()
    mod = open(sys.argv[2]).read() if len(sys.argv) > 3 else None
    out, merged = pack(main, mod, sys.argv[3] if len(sys.argv) > 3 else None)
    open(sys.argv[-1] if len(sys.argv) > 3 else sys.argv[2], 'w').write(out)
    print(len(main) + (len(mod) if mod else 0), '->', len(out))
