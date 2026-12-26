"""Produce a portable comparison and keep the model boundary on each row."""
import csv
from pathlib import Path
import re
import math

q = Path('build/physical')
report = Path('reports/v5')
evidence = report/'physical'
evidence.mkdir(parents=True,exist_ok=True)
techs = ['sky130hd','nangate45','asap7']
parts = ['core','devices','fabric','tile','cache64','cache128','muldiv',
         'pmp','machine','sv39','execute','decompress','amo']
ranked = [p for p in parts if p not in ('core','cache128')]
columns = ['cells','MOS','mm2','dynamic_mW','leakage_mW','total_mW']
volts = [1.8,1.1,0.7]
data = {}
rows = {}
summary = []

def row(block, boundary, metric, value):
    rows.setdefault((block,boundary,metric),["NA"]*3)[techs.index(t)] = (
        'NA' if value is None else f'{value:.7g}' if isinstance(value,float) else value)

def cdl(tech):
    counts = {}
    for file in Path(f'build/qual/orfs/flow/platforms/{tech}/cdl').glob('*.cdl'):
        for line in file.read_text().splitlines():
            if line.upper().startswith('.SUBCKT '):
                cell = line.split()[1]
                counts[cell] = 0
            elif line.startswith('M'):
                mult = re.search(r'\bm=(\d+)\b',line,re.I)
                counts[cell] += int(mult[1]) if mult else 1
            elif line.startswith('X'):
                counts[cell]=None
    return counts

def power(text):
    i,s,l,p = map(float,re.findall(r'^Total\s+([\d.e+-]+)\s+([\d.e+-]+)\s+([\d.e+-]+)\s+([\d.e+-]+)',text,re.M)[-1])
    return [(i+s)*1e3,l*1e3,p*1e3]

def add(*a):
    return [None if None in values else sum(values) for values in zip(*a)]

def scale(x,n):
    return [None if v is None else n*v for v in x]

def timing(text):
    slack=float(re.findall(r'([-\d.]+)\s+slack \(',text)[-1])
    required=1000-slack*unit
    return required,1000/required

def resources(name,model,v):
    for k,val in zip(columns,v): row(name,model,k,val)
    row(name,model,'W_per_mm2',v[-1]*0.001/v[2])

def efficiency(name,model,p,ipc):
    row(name,model,'nJ_per_WB',p/ipc)
    row(name,model,'MIPS_per_W',1000*ipc/p)

def trace_ipc(work):
    retired = {}
    clock = 0
    with (q/f'{work}.vcd').open() as file:
        for line in file:
            if '$var wire 64' in line and ' retired ' in line:
                key = line.split()[3]
            if line.startswith('#'):
                clock = int(line[1:])//1000000
                if clock>2112: break
            elif line.startswith('b') and line.split()[1]==key:
                value=int(line.split()[0][1:],2)
            elif line.strip()=='$enddefinitions $end':
                value=0
            if line.startswith('#') and int(line[1:])%1000000==500000 and clock in (64,2112):
                retired[clock]=value
    return (retired[2112]-retired[64])/2048

with open('build/qual/matrix.csv') as f:
    matrix = {(r['case'],r['n']):int(r['retired'])/int(r['clocks'])
              for r in csv.DictReader(f) if (r['ram'],r['delay'],r['seed'])==('64','3','fixed')}
single = matrix['scale','1']
multi = matrix['scale','8']
shared = matrix['contended','8']

window_ipc={w:trace_ipc(w) for w in ('stream','idle','load')}
for t,voltage in zip(techs,volts):
    for name,ipc in window_ipc.items():
        row('core',name+' trace cycles 64 through 2111','WB_per_clock',ipc)
    unit = 0.001 if t=='asap7' else 1
    counts=cdl(t)
    row('library','nominal TT 25C','V',voltage)
    row('library','reference node','nm',[130,45,7][techs.index(t)])
    row('library','nominal TT','temperature_C',25)
    d={}
    for b in parts:
        stem=f'{b}-{t}'
        path=q/stem
        if b in ('core','devices'):
            path=Path('build/qual')/(stem+('-fast' if b=='core' else ''))
        log=path.with_suffix('.log').read_text()
        area=float(re.findall(r'Chip area for module .*?: ([\d.]+)',log)[-1])/1e6
        # Exclude Yosys scope metadata and verify cell totals.
        section=log.rsplit('Number of cells:',1)[1].split('Chip area')[0]
        cells={k:int(n) for k,n in re.findall(r'^\s+([\w$]+)\s+(\d+)\s*$',section,re.M)}
        assert sum(cells.values())==int(section.split()[0]),(stem,cells)
        cells.pop('$scopeinfo',None)
        assert all(not k.startswith('$') for k in cells)
        if counts: assert all(counts[k] for k in cells)
        mos=sum(counts[k]*n for k,n in cells.items()) if counts else None
        sta=(q/f'{stem}.sta').read_text()
        delay,mhz=timing(sta)
        arrival=float(re.search(r'([\d.]+)\s+data arrival time',sta)[1])*unit
        v=[sum(cells.values()),mos,area,*power(sta)]
        d[b]=(v,delay)
        model='isolated pre-layout 1MHz uniform'
        resources(b,model,v)
        row(b,model,'required_ns',delay)
        row(b,model,'data_arrival_ns',arrival)
        row(b,model,'setup_proxy_MHz',mhz)
        for key in ('Startpoint','Endpoint'):
            row(b,model,key,re.search(key+r': (\S+)',sta)[1])
        summary.append(stem+'\n'+section.strip()+'\narea_um2 '+str(area*1e6)+'\n'+
                       '\n'.join(line.rstrip() for line in sta.splitlines()
                                 if re.search('Startpoint|Endpoint|slack |^Total |data arrival time',line)))
    data[t]=d
    for label,key in [('area',lambda b:d[b][0][2]),('delay',lambda b:d[b][1]),('power',lambda b:d[b][0][-1])]:
        for i,b in enumerate(sorted(ranked,key=key,reverse=True)[:10],1):
            row('rank '+str(i),'isolated pre-layout',label,b)
    v={k:val[0] for k,val in d.items()}
    core=v['core']
    mhz=1000/d['core'][1]
    eight=scale(core,8)
    resources('cores8','8x pre-layout uniform',eight)
    # The deeper banks are mathematical equivalents in chunks of 128 lines.
    l1,l2,l3=scale(v['cache64'],16),scale(v['cache128'],16),scale(v['cache128'],8)
    hierarchy=add(l1,l2,l3)
    fabric=add(v['fabric'],scale(v['tile'],8))
    server=add(eight,hierarchy,fabric,v['devices'])
    scenario='replicated standard cells 1MHz uniform'
    for label,vals in [('L1_all',l1),('L2_all',l2),('L3',l3),('caches',hierarchy),
                       ('tile_glue8_plus_fabric',fabric),('server_logic',server)]:
        resources(label,scenario,vals)
        row(label,scenario,'setup_MHz',None)
    for util in (0.35,0.55):
        row('server_logic',scenario,f'floorplan_mm2_at_{util}',server[2]/util)
        row('server_logic',scenario,f'square_side_mm_at_{util}',math.sqrt(server[2]/util))
    row('cores8','independent copies','system_clock_MHz',None)
    row('cores8','independent copies','system_critical_ns',None)
    row('cores8','RTL shared counters','WB_per_clock',shared)
    row('cores8','shared counters x isolated setup proxy','MIPS',mhz*shared)
    for label,ipc,p in [('core',single,core[-1]),('cores8',multi,eight[-1])]:
        row(label,'RTL stream','WB_per_clock',ipc)
        row(label,'stream IPC x isolated setup proxy','MIPS',mhz*ipc)
        row(label,'one WB per hart per cycle x isolated setup proxy','MIPS',mhz*(8 if label=='cores8' else 1))
        efficiency(label,scenario,p,ipc)
    efficiency('server_logic',scenario,server[-1],multi)
    for level in ['L1','L2','L3']:
        row(level,'compatible SRAM','mm2',None)
    for label in ['core','cores8','caches','tile_glue8_plus_fabric','complete_SoC']:
        if label not in ('core','cores8'):
            for metric in ('measured_IPC','isolated_workload_nJ_per_WB','workload_MIPS_per_W','workload_MIPS'):
                row(label,'unavailable',metric,None)
        for field in ['achievable_MHz','full_load_mW']:
            row(label,'unavailable',field,None)
        row(label,'unavailable','silicon_idle_mW',None)
    for k in columns+['die_side_mm','W_per_mm2','required_ns','nJ_per_WB','MIPS_per_W','MIPS']:
        row('complete_SoC','unavailable',k,None)
    for work in ['idle','stream','load']:
        f=q/f'{t}.{work}.power'
        assert 'Total ' in f.read_text(), f
        text=f.read_text()
        assert 'STA-2402' not in text and 'ERROR' not in text
        model='gate SAIF 1MHz '+work
        row('core',model,'annotated_pins',int(re.search(r'Annotated (\d+)',text)[1]))
        row('core',model,'unannotated_pins',int(re.search(r'unannotated\s+(\d+)',text)[1]))
        p=power(text)
        for label,n in [('core',1),('cores8',8)]:
            m=model if n==1 else '8x '+model
            for k,val in zip(columns[3:],p): row(label,m,k,n*val)
            row(label,m,'W_per_mm2',p[-1]*0.001/core[2])
            if work!='idle':
                ipc=window_ipc[work] if n==1 else (multi if work=='stream' else n*window_ipc[work])
                efficiency(label,m,n*p[-1],ipc)
                row(label,m,'MIPS_at_1MHz',ipc)
                row(label,m,'projected_MIPS_at_isolated_setup',mhz*ipc)
    placed=(q/f'{t}.stream.placed').read_text()
    model='CTS with placement RC stream 1MHz'
    row('core',model,'square_side_um',float(re.search(r'Footprint .* ([.\d]+)',placed)[1]))
    if 'STA-2402' not in placed and 'Total ' in placed:
        p=power(placed)
        for k,val in zip(columns[3:],p): row('core',model,k,val)
        row('core',model,'clock_group_mW',float(re.search(r'^Clock\s+\S+\s+\S+\s+\S+\s+(\S+)',placed,re.M)[1])*1000)
        efficiency('core',model,p[-1],window_ipc['stream'])
    for level,macro,num in [('L1','64x64',128),('L2','256x16',256),('L3','1024x32',16)]:
        area=None
        if t!='sky130hd':
            if t=='asap7':
                macro,num={'L1':('64x256',32),'L2':('256x256',16),'L3':('256x256',8)}[level]
            lef=next(Path(f'build/qual/orfs/flow/platforms/{t}/lef').glob(f'fakeram*_{macro}.lef'))
            x,y=re.search(r'SIZE ([.\d]+) BY ([.\d]+)',lef.read_text()).groups()
            area=float(x)*float(y)*num/1e6
        row(level,'FakeRAM LEF data only','mm2',area)

    for b in ('devices','core'):
        path=q/f'{b}-{t}.route'
        text=path.read_text()
        if 'Design area' not in text or '[ERROR' in text:
            raise ValueError(f'Incomplete route {path}')
        row(b,'placed CTS','clock_buffers',int(re.search(r'Created (\d+) clock buffers',text)[1]))
        row(b,'placed CTS','area_um2',float(re.search(r'Design area ([.\d]+)',text)[1]))
        stages=['placed CTS','global routing','detailed route RCX']
        checks=re.findall(r'([-\d.]+)\s+slack \(',text)
        assert len(checks)>=2, path
        for label,slack in zip(stages,checks):
            required=1000-float(slack)*unit
            row(b,label,'required_ns',required)
            row(b,label,'slack_to_100MHz_ns',10-required)
            row(b,label,'setup_proxy_MHz',1000/required)
            if b=='core':
                row(b,label,'stream_proxy_MIPS',1000/required*single)
                row(b,label,'load_proxy_MIPS',1000/required*window_ipc['load'])
                row('cores8',label+' core clock projection','stream_proxy_MIPS',1000/required*multi)
        for label,clock in zip(stages if 'STA-2402' not in text else [],re.findall(r'^Clock\s+\S+\s+\S+\s+\S+\s+(\S+)',text,re.M)):
            row(b,label,'clock_group_mW',float(clock)*1000)
        side=re.search(r'Die BBox:.*\(\s*([\d.]+)\s+([\d.]+)\s*\) um',text)
        row(b,'placed CTS','floorplan_width_um',float(side[1]))
        row(b,'placed CTS','floorplan_height_um',float(side[2]))
        if b=='devices':
            for metric,pattern in [('wire_um',r'Total wire length = (\d+) um'),('vias',r'Total number of vias = (\d+)')]:
                row(b,'detailed routing',metric,int(re.findall(pattern,text)[-1]))
            for label,watts in zip(stages if 'STA-2402' not in text else [],re.findall(r'^Total\s+[\d.e+-]+\s+[\d.e+-]+\s+[\d.e+-]+\s+([\d.e+-]+)',text,re.M)):
                row(b,label,'vectorless_mW',float(watts)*1000)
            violations=re.findall('Number of violations = (\\d+)',text)
            row(b,'detailed routing','last_violations',int(violations[-1]) if violations else None)
            if violations and int(violations[-1])!=0:
                for key in list(rows):
                    if key[:2]==('devices','detailed route RCX'): rows[key][techs.index(t)]='NA'
        if b=='core':
            target=(q/f'core-{t}.100').read_text()
            setup,hold=re.findall(r'([-\d.]+)\s+slack \(',target)
            for mode,val in [('setup',setup),('hold',hold)]:
                row(b,'100MHz reloaded global route',mode+'_slack_ns',float(val)*unit)
            (evidence/f'core-{t}.100.txt').write_text(
                '\n'.join(line.rstrip() for line in target.splitlines())+'\n')
            row(b,'post global route','launch',re.findall(r'^Startpoint: (\S+)',text,re.M)[-1])
            row(b,'post global route','capture',re.findall(r'^Endpoint: (\S+)',text,re.M)[-1])
        selected = ('Total wire length =','Total number of vias =','Startpoint:', 'Endpoint:', 'Design area', 'Clock ', 'Total  ')
        excerpts=[line.rstrip() for line in text.splitlines() if line.startswith(selected) or
                  re.search(r'slack \(|Number of violations =|Created \d+ clock buffers|STA-2402|Total number of sinks:',line)]
        (evidence/f'{b}-{t}.txt').write_text('\n'.join(excerpts)+'\n')
    act=[]
    for file in sorted(q.glob(f'{t}.*.power'))+[q/f'{t}.stream.placed']:
        if file.suffix=='.power':
            act.append(file.with_suffix('.sim').read_text().strip())
        act.append(file.name)
        act.extend(line.rstrip() for line in file.read_text().splitlines() if not line.startswith('['))
    (evidence/f'{t}-activity.txt').write_text('\n'.join(act)+'\n')

with (report/'physical.csv').open('w') as f:
    out=csv.writer(f,lineterminator='\n')
    out.writerow(['boundary','method','metric',*techs])
    for key,values in rows.items():
        assert len(values)==3,(key,values)
        out.writerow([*key,*values])
(evidence/'mapping.txt').write_text('\n\n'.join(summary)+'\n')

import hashlib
inputs = [Path('build/qual/matrix.csv'),Path('build/qual/scale-1.bin'),q/'load.bin',q/'idle.bin']
for tech in techs:
    inputs.extend([Path(f'build/qual/core-{tech}-fast.v'),Path(f'build/qual/devices-{tech}.v')])
    inputs.extend(q/f'{tech}.{mode}.saif' for mode in ('idle','load','stream'))
with (evidence/'inputs.sha256').open('w') as out:
    for file in inputs:
        out.write(hashlib.sha256(file.read_bytes()).hexdigest()+'  '+str(file)+'\n')
