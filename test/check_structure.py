#!/usr/bin/env python3
# Copyright (c) 2026 Tiago M Dias
# SPDX-License-Identifier: Apache-2.0
"""Text-level consistency checks, NOT a Verilog compiler or simulator."""
from pathlib import Path
import re
from itertools import permutations
import json

ROOT = Path(__file__).resolve().parents[1]
RTL = ROOT / 'src'
TOP = 'tt_um_tmdias_traffic_light_controller'
modules = {}
raw = {}
for path in sorted(RTL.glob('*.v')):
    source = path.read_text()
    for marker in ('Author      : Tiago M Dias', 'Email       : tiago.dias@isel.pt',
                   'Revision    : 1.0', 'SPDX-License-Identifier: Apache-2.0'):
        assert marker in source, (path, marker)
    assert 'processing_unit' not in source, path
    assert source.count('`default_nettype none') == 1
    assert source.rstrip().endswith('`default_nettype wire')
    body = re.sub(r'//[^\n]*', '', source)
    name = re.search(r'\bmodule\s+(\w+)', body)[1]
    assert name == path.stem and name not in modules
    # The approved sources use ANSI-style declarations, one name per port.
    header = body[:body.index(');')]
    ports = dict((m[2], m[1] or '1') for m in re.finditer(
        r'\b(?:input|output)\s+(?:wire|reg)\s*(\[[^\]]+\])?\s*(\w+)', header))
    modules[name] = ports
    raw[name] = body
assert len(modules) == 13
assert TOP in modules
assert set(modules[TOP]) == {'ui_in','uo_out','uio_in','uio_out','uio_oe','ena','clk','rst_n'}
assert set(modules['hex_to_7seg_decoder']) == {'num','en', *('seg_'+c for c in 'abcdefg')}
assert set(modules['dff']) == {'clk','rst','d','q'}
assert set(modules['down_counter']) == {'clk','pl','d','q','tc'}

# Check that each named port association has a matching declaration.
# For this source style, signal widths are numeric or width-parameterized.
count = 0
for parent, body in raw.items():
    signals = dict(modules[parent])
    for m in re.finditer(r'\b(?:wire|reg|localparam)\s*(\[[^\]]+\])?\s*(\w+)', body):
        signals[m[2]] = m[1] or '1'
    for child in modules:
        if child == parent:
            continue
        pattern = rf'\b{child}\s*(?:#\s*\(\s*\.width\s*\(\s*(\d+)\s*\)\s*\)\s*)?(u_\w+)\s*\((.*?)\);'
        for match in re.finditer(pattern, body, re.S):
            width, name, connections = match.groups()
            associations = re.findall(r'\.(\w+)\s*\(\s*([^()]+?)\s*\)', connections)
            assert len(associations) == len(modules[child])
            assert set(p for p, _ in associations) == set(modules[child]), (parent, name)
            def bits(spec):
                if spec == '1': return 1
                if spec == '[width-1:0]':
                    assert width is not None, (parent, name)
                    return int(width)
                hi, lo = map(int, re.fullmatch(r'\[(\d+):(\d+)\]', spec).groups())
                return hi-lo+1
            for port, expr in associations:
                expr = expr.strip()
                if expr in signals:
                    actual = bits(signals[expr])
                else:
                    literal = re.fullmatch(r"(\d+)'[bdh][0-9a-fA-F]+", expr)
                    assert literal, (parent, name, port, expr)
                    actual = int(literal[1])
                assert actual == bits(modules[child][port]), (parent,name,port,actual)
            count += 1
assert count == 13, count  # six top-level instances and seven controller instances
metadata = (ROOT/'info.yaml').read_text()
makefile = (ROOT/'test/Makefile').read_text()
assert set(re.findall(r'^\s*-\s+([\w]+\.v)\s*$', metadata, re.M)) == {n+'.v' for n in modules}
assert set(re.findall(r'\b(\w+\.v)\b', makefile.split('ifneq')[0])) == {n+'.v' for n in modules}
assert re.search(r'^\s*top_module:\s*'+TOP+r'\s*$', metadata, re.M)
assert len(re.findall(r'^\s*(?:ui|uo|uio)\[\d\]:', metadata, re.M)) == 24
assert json.loads((RTL/'config.json').read_text())['CLOCK_PORT'] == 'clk'
print(f'PASS: {len(modules)} RTL modules, {count} instances, named ports and widths, source lists, headers, 24 I/O labels.')

# Evaluate the literal Moore output equations in the actual RTL against
# an independently listed state/output table, for every state.
cu = raw['control_unit']
state = {n:int(c,2) for n,c in re.findall(r"localparam\s+\[2:0\]\s+st_(\w+)\s*=\s*3'b([01]{3});",cu)}
expected = {
    'init_config': (0, 'red yellow green load_config rst_guard rst_button'),
    'green_guard': (3, 'green en_guard sel_r_y'),
    'green': (1, 'green sel_r_y'),
    'load_yellow': (7, 'yellow sel_r_y pl_r_y rst_button'),
    'yellow': (5, 'yellow sel_r_y'),
    'setup_red': (4, 'red'),
    'load_red': (6, 'red pl_r_y'),
    'red': (2, 'red en_seg7 rst_guard'),
}
assert state == {n:c for n,(c,_) in expected.items()}
out = {n:expr for n,expr in re.findall(r'assign\s+(\w+)\s*=\s*([^;]+);',cu) if n != 'state'}
assert len(out)==10
for expr in out.values():
    assert re.fullmatch(r'\s*\(state_reg\s*==\s*st_\w+\)\s*(?:\|\s*\(state_reg\s*==\s*st_\w+\)\s*)*',expr)
active = {c:{n for n,expr in out.items() if s in re.findall(r'==\s*st_(\w+)',expr)} for s,c in state.items()}
for s,(c,signals) in expected.items():
    assert active[c] == set(signals.split()), (s, active[c])
print('PASS: all 80 Moore output/state combinations match the approved table.')

# Analyze intermediate binary codes on the eight normal transitions.
# This is not a gate-delay or reconvergent-path hazard analysis.
sequence=list(expected)
transitions=list(zip(sequence,sequence[1:]+['green_guard']))
critical={'pl_r_y','rst_guard','rst_button','sel_r_y'}
for src,dst in transitions:
    a,b=state[src],state[dst]
    differing=[i for i in range(3) if (a^b)&(1<<i)]
    hazards=set()
    for order in permutations(differing):
        path=[a]
        for bit in order:
            path.append(path[-1]^(1<<bit))
        for signal in out:
            values=[int(signal in active[c]) for c in path]
            changes=sum(x!=y for x,y in zip(values,values[1:]))
            if changes>int(values[0]!=values[-1]): hazards.add(signal)
    assert not hazards & critical, (src,dst,hazards)
    print(f'  {src:12s} -> {dst:12s}: intermediate-code pulses: {", ".join(sorted(hazards)) or "none"}')
print('PASS: no intermediate-code pulse in the four critical signals on normal state transitions.')
print('LIMITATION: no HDL elaboration, simulation, synthesis, reset-path hazard or physical timing verification was performed.')
