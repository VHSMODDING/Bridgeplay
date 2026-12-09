// dgVoodoo2: a per-game switch in the Graphics section of the Wine panel, off by default,
// written as BRIDGEPLAY_DGVOODOO only when it differs from the confs, and hidden on DXVK,
// which the run script never pairs with dgVoodoo2.
'use strict';
const { panel, walk, details, runner, FORMS } = require('./harness');

const emit = process.argv[2];
if (!emit) { console.error('usage: dgvoodoo.js <emit>'); process.exit(2); }

const LABEL = 'dgVoodoo2';
const NONE = { g: {}, a: {}, e: {}, d: {} };

let failed = 0;
for (const form of Object.keys(FORMS)) {
  const { render: P, written } = panel(emit, form);
  const t = runner(form);
  const nodes = (o, over) => walk(P({ details: details(o, over) }));
  const row = ns => ns.find(x => x.type === 'Toggle' && x.props.label === LABEL);
  const last = () => written.length ? written[written.length - 1].opts : '';

  globalThis.MSCXFx = NONE;
  const r = nodes('');
  t.ok(!!row(r) && row(r).props.checked === false, 'a Wine game shows the switch, off by default');
  const gfx = r.find(x => x.type === 'Section' && walk(x.props.children).includes(row(r)));
  t.ok(!!gfx && /^Graphics/.test(gfx.props.label), 'it sits in the Graphics section');
  t.ok(!row(nodes('', { vecPlatforms: ['osx'], strCompatToolName: '' })), 'a native Mac game has no such switch');
  t.ok(!row(nodes('BRIDGEPLAY_BACKEND=dxvk %command%')), 'DXVK hides it');
  t.ok(!!row(nodes('BRIDGEPLAY_BACKEND=dxmt %command%')), 'DXMT shows it');

  written.length = 0;
  row(r).props.onChange(true);
  t.ok(last().trim() === 'BRIDGEPLAY_DGVOODOO=1 %command%', `on writes BRIDGEPLAY_DGVOODOO=1 (${last()})`);
  const on = nodes('BRIDGEPLAY_DGVOODOO=1 %command%');
  t.ok(row(on).props.checked === true, 'a game set to 1 shows the switch on');
  written.length = 0;
  row(on).props.onChange(false);
  t.ok(last() === '', `off again drops the argument (${JSON.stringify(last())})`);

  globalThis.MSCXFx = { g: { BRIDGEPLAY_DGVOODOO: '1' }, a: {}, e: {}, d: {} };
  t.ok(row(nodes('')).props.checked === true, 'a conf with DGVOODOO=1 shows on');
  written.length = 0;
  row(nodes('')).props.onChange(false);
  t.ok(last().trim() === 'BRIDGEPLAY_DGVOODOO=0 %command%', `off over that conf writes 0 (${last()})`);

  globalThis.MSCXFx = NONE;
  const btn = nodes('BRIDGEPLAY_DGVOODOO=1 %command%').find(x => x.type === 'button');
  written.length = 0;
  btn && btn.props.onClick();
  t.ok(!!btn && !last().includes('DGVOODOO'), `Use Bridgeplay defaults drops it (${last()})`);
  delete globalThis.MSCXFx;
  failed += t.failed;
}
console.log(failed ? `\n${failed} failure(s)` : '\ndgVoodoo2: in Graphics, off by default, hidden on DXVK');
process.exit(failed ? 1 : 0);
