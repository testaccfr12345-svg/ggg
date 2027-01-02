#!/usr/bin/env python3
"""script2words.py [M2 ...]: story/script_*.json -> src/missions/<ID>_Words.lua (all words of a mission, never typed by hand).
Form: W.lines[id] = { who, text, say?, mood, fx, gap }, W.phone[id] = { who, text, stay, gap }, W.objectives[n], W.captions[id] = { title, line },
W.hints[beat] = { .. }, W.papers[id] = { title, kind, lines }, W.scenes[id] = the order list of the scene as written."""
import json, sys, pathlib
C = pathlib.Path(__file__).resolve().parent.parent
def q(s):
    return '"' + str(s).replace('\\', '\\\\').replace('"', '\\"').replace('\n', '\\n') + '"'
def lua(v, d=0):
    if isinstance(v, bool): return 'true' if v else 'false'
    if v is None: return 'nil'
    if isinstance(v, (int, float)): return ('%.3f' % v).rstrip('0').rstrip('.') if isinstance(v, float) else str(v)
    if isinstance(v, str): return q(v)
    if isinstance(v, list): return '{ ' + ', '.join(lua(x) for x in v) + ' }' if v else '{}'
    out = []
    for k, x in v.items():
        if x is None or x == '': continue
        key = k if str(k).isidentifier() and k not in ('end', 'and', 'or', 'not', 'if', 'do', 'in', 'for', 'then', 'nil', 'true', 'false', 'goto', 'repeat', 'until', 'while', 'local', 'return', 'function', 'break', 'else', 'elseif') else '[' + (str(k) if str(k).isdigit() else q(k)) + ']'
        out.append(f'{key} = {lua(x)}')
    return '{ ' + ', '.join(out) + ' }' if out else '{}'
def block(name, table):
    if not table: return f'W.{name} = {{}}\n'
    s = f'W.{name} = {{\n'
    for k, v in table.items():
        key = '[' + (str(k) if str(k).isdigit() else q(k)) + ']'
        s += f'\t{key} = {lua(v)},\n'
    return s + '}\n'
def main():
    want = set(sys.argv[1:])
    fx = C / 'story' / 'fixes.json'  # { line id: { text, say, mood } }: small changes of main (voices that get uploaded stay clean), they beat the script
    fixes = json.load(open(fx)) if fx.exists() else {}
    for f in sorted((C / 'story').glob('script_*.json')):
        d = json.load(open(f)); m = d.get('mission', f.stem[7:].upper())
        if f.stem == 'script_barks':  # the shouts go to Barks.lua (script2barks.py); here only the talks between guards
            m, said = 'CHAT', {o.get('line') for s in d['scenes'] for o in s['order']}
            d['lines'] = {i: l for i, l in d['lines'].items() if i in said}
        if want and m not in want: continue
        for i, c in fixes.items():
            if i in d.get('lines', {}):
                if 'text' in c and 'say' not in c: d['lines'][i].pop('say', None)
                d['lines'][i].update(c)
        lines = {i: {'who': l['who'], 'text': l['text'], 'say': l.get('say'), 'mood': l.get('mood'), 'fx': l.get('fx', 'dry'), 'gap': l.get('gap', 0.4), 'old': l.get('old')} for i, l in d.get('lines', {}).items()}
        phone = {}
        for i, t in d.get('texts', {}).items():
            n = len(t['text']); phone[i] = {'who': t['from'], 'text': t['text'], 'stay': round(max(2.6, 1.2 + n / 14), 2), 'gap': round(max(1.5, 0.6 + n / 18), 2), 'when': t.get('when')}
        papers = d.get('papers', {})
        out = '-- Made by tools/script2words.py from story/' + f.name + '. Change the words there, not here.\nlocal W = {}\n'
        out += f'W.id, W.title = {q(m)}, {q(d.get("title", ""))}\n'
        out += block('lines', lines) + block('phone', phone) + block('objectives', d.get('objectives', {})) + block('captions', d.get('captions', {})) + block('hints', d.get('hints', {})) + block('papers', papers)
        out += block('scenes', {s['id']: {'kind': s.get('kind'), 'cast': s.get('cast'), 'order': s.get('order')} for s in d.get('scenes', [])})
        out += 'return W\n'
        p = C / 'src' / 'missions' / f'{m}_Words.lua'
        p.write_text(out); print(p.name, len(lines), 'lines,', len(phone), 'texts,', len(papers), 'papers,', len(d.get('scenes', [])), 'scenes')
main()
