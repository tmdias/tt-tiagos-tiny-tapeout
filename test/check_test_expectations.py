# Copyright (c) 2026 Tiago M Dias
# SPDX-License-Identifier: Apache-2.0
"""Check the test expectations against a separate cycle model, not HDL.

This lightweight test harness deliberately substitutes a Python model for the
simulated DUT. Run independently from cocotb and never treat its results as
RTL or physical validation.
"""
import sys, types, asyncio, importlib.util
from pathlib import Path
class Signal:
    def __init__(self,v=0, read=None, write=None): self.v=v;self.read=read;self.write=write
    @property
    def value(self): return self.read() if self.read else self.v
    @value.setter
    def value(self,v):
        prev=self.v;self.v=int(v)
        if self.write: self.write(prev,self.v)
class Reference:
    def __init__(self):
        self.sync=0; self.state=0; self.div=0;self.guard=0;self.red=9;self.up=0;self.down=0;self.req=0;self.hist=[0]*4;self.filtered=0
        self.ui_in=Signal();self.uio_in=Signal();self.ena=Signal()
        self.rst_n=Signal(1,write=lambda old,new:self.reset() if not new else None)
        self.clk=Signal(write=lambda old,new:self.edge() if not old and new else None)
        self.uo_out=Signal(read=self.display);self.uio_out=Signal(read=self.io);self.uio_oe=Signal(255)
    def reset(self):
        self.sync=0;self.state=0;self.div=0;self.guard=0;self.red=9;self.up=0;self.req=0;self.hist=[0]*4;self.filtered=0
    def edge(self):
        if not self.rst_n.value: self.reset();return
        if self.sync<2: self.sync+=1;return
        s=self.state
        if s==0:
            self.guard=(self.ui_in.value>>1)&7;self.red=(self.ui_in.value>>4) or 9;new=3
        elif s==3: new=1 if self.up==self.guard else s
        elif s==1: new=7 if self.req else s
        elif s==7: new=5
        elif s==5: new=4 if self.down==0 else s
        elif s==4: new=6
        elif s==6: new=2
        else: new=3 if self.down==0 else s
        before=self.div; self.div=(self.div+1)%1024
        if not before&512 and self.div&512:
            if s==3: self.up=(self.up+1)%8
            if s not in (7,6):self.down=(self.down-1)%16
        if not before&8 and self.div&8:
            # newest raw stored in stage 0; older raw history at 1,2,3
            votes=self.hist[1:4]
            prior=self.filtered
            if all(votes): self.filtered=1
            elif not any(votes):self.filtered=0
            self.hist=[self.ui_in.value&1]+self.hist[:3]
            if self.filtered and not prior and new not in (0,7):self.req=1
        self.state=new
        if new in (0,2):self.up=0
        if new in (0,7):self.req=0
        if new==7:self.down=4
        if new==6:self.down=self.red
    def io(self):
        lights={0:7,3:4,1:4,7:2,5:2,4:1,6:1,2:1}[self.state]
        return lights|(self.state<<3)|((self.div>>9)<<6)|((self.up==self.guard)<<7)
    def display(self):
        codes=(63,6,91,79,102,109,125,7,127,111,119,124,57,94,121,113)
        return (self.req<<7)|(codes[self.down] if self.state==2 else 0)
# Minimal test API shim; no HDL simulator is involved.
coco=types.ModuleType('cocotb'); coco.test=lambda:lambda f:f
trig=types.ModuleType('cocotb.triggers')
async def Timer(*a,**kw): pass
trig.Timer=Timer
sys.modules['cocotb']=coco;sys.modules['cocotb.triggers']=trig
spec=importlib.util.spec_from_file_location('pin_tests', Path(__file__).with_name('test.py'))
m=importlib.util.module_from_spec(spec);spec.loader.exec_module(m)
for n in ('default_cycle_and_pending_during_red','zero_guard_short_red_and_held_button','maximum_configuration_and_reset'):
    asyncio.run(getattr(m,n)(Reference()))
    print('PASS reference model (NOT HDL):', n)
