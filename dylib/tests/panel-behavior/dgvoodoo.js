// dgVoodoo2: an entry of its own in the Graphics list, beside D3DMetal, DXMT, DXVK and WineD3D,
// so a player tries each one from the same place. Picking it writes BRIDGEPLAY_DGVOODOO=1 on
// D3DMetal; picking anything else drops it (or writes 0 over a conf that turns it on).
'use strict';
const { panel, walk, details, runner, FORMS } = require('./harness');

const emit = process.argv[2];
if (!emit) { console.error('usage: dgvoodoo.js <emit>'); process.exit(2); }

const NONE = { g: {}, a: {}, e: {}, d: {} };
const HINT = /^Needs dgVoodoo2/;

let failed = 0;
for (const form of Object.keys(FORMS)) {
  const { render: P, written } = panel(emit, form);
  const t = runner(form);
  const nodes = (o, over) => walk(P({ details: details(o, over) }));
  const gfx = ns => ns.find(x => x.type === 'Dropdown');
  const picked = o => gfx(nodes(o)).props.selectedOption;
  const hinted = ns => ns.some(x => typeof x === 'string' ? HINT.test(x) : HINT.test(String(x.props && x.props.children || '')));
  const last = () => written.length ? written[written.length - 1].opts : '';
  const pick = (o, data) => { written.length = 0; gfx(nodes(o)).props.onChange({ data }); return last().trim(); };

  globalThis.MSCXFx = NONE;
  t.ok(gfx(nodes('')).props.rgOptions.some(x => x.data === 'dgvoodoo'), 'the Graphics list offers dgVoodoo2');
  t.ok(!nodes('').some(x => x.type === 'Toggle' && x.props.label === 'dgVoodoo2'), 'no separate dgVoodoo2 switch');
  t.ok(!hinted(nodes('')), 'no dgVoodoo2 hint until it is picked');

  t.ok(pick('', 'dgvoodoo') === 'CX_GRAPHICS_BACKEND=d3dmetal BRIDGEPLAY_DGVOODOO=1 %command%',
       `picking it writes D3DMetal and DGVOODOO=1 (${last()})`);
  const on = 'CX_GRAPHICS_BACKEND=d3dmetal BRIDGEPLAY_DGVOODOO=1 %command%';
  t.ok(picked(on) === 'dgvoodoo', 'a game set that way shows dgVoodoo2');
  t.ok(picked('BRIDGEPLAY_DGVOODOO=1 %command%') === 'dgvoodoo', 'DGVOODOO=1 alone shows dgVoodoo2');
  t.ok(picked('CX_GRAPHICS_BACKEND=dxvk BRIDGEPLAY_DGVOODOO=1 %command%') === 'dxvk', 'DXVK wins, as in the run script');
  t.ok(hinted(nodes(on)), 'picked, it says dgVoodoo2 must be installed');
  t.ok(!nodes(on).some(x => x.type === 'Toggle' && x.props.label === 'DLSS'), 'no DLSS row for dgVoodoo2');

  t.ok(pick(on, 'dxmt') === 'CX_GRAPHICS_BACKEND=dxmt %command%', `DXMT after it drops DGVOODOO (${last()})`);
  t.ok(pick(on, '') === '', `Automatic after it clears the line (${JSON.stringify(last())})`);

  globalThis.MSCXFx = { g: { BRIDGEPLAY_DGVOODOO: '1' }, a: {}, e: {}, d: {} };
  t.ok(picked('') === 'dgvoodoo', 'a conf with DGVOODOO=1 shows dgVoodoo2');
  t.ok(pick('', 'd3dmetal') === 'CX_GRAPHICS_BACKEND=d3dmetal BRIDGEPLAY_DGVOODOO=0 %command%',
       `D3DMetal over that conf writes 0 (${last()})`);
  t.ok(pick('', 'dgvoodoo') === 'CX_GRAPHICS_BACKEND=d3dmetal %command%', `the conf already gives DGVOODOO=1 (${last()})`);

  globalThis.MSCXFx = NONE;
  const btn = nodes(on).find(x => x.type === 'button');
  written.length = 0;
  btn && btn.props.onClick();
  t.ok(!!btn && !last().includes('DGVOODOO'), `Use Bridgeplay defaults drops it (${last()})`);
  delete globalThis.MSCXFx;
  failed += t.failed;
}
console.log(failed ? `\n${failed} failure(s)` : '\ndgVoodoo2: one entry in the Graphics list, on D3DMetal');
process.exit(failed ? 1 : 0);
