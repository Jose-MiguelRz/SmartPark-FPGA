import os, json, glob, shutil, subprocess, zipfile
run = sorted(glob.glob('/content/smartpark/runs/RUN_*'), key=os.path.getmtime)[-1]
out = '/content/entrega'; os.makedirs(out, exist_ok=True)
gds = glob.glob(run + '/final/gds/*.gds')[0]
pngs = glob.glob(run + '/**/*.png', recursive=True)
print('PNG del flujo:', pngs[:5])
lyp = (glob.glob(os.path.expanduser('~/.volare') + '/**/sky130A.lyp', recursive=True) or [None])[0]
print('LYP:', lyp)
try:
    import klayout.lay as lay
except ImportError:
    subprocess.run('pip -q install klayout', shell=True); import klayout.lay as lay
for nombre, w, capas in [('layout_smartpark.png', 2400, None)]:
    lv = lay.LayoutView()
    lv.load_layout(gds, True)
    if lyp: lv.load_layer_props(lyp)
    lv.max_hier(); lv.zoom_fit()
    lv.save_image(out + '/' + nombre, w, w)
lv = lay.LayoutView(); lv.load_layout(gds, True)
if lyp: lv.load_layer_props(lyp)
lv.max_hier(); bb = lv.active_cellview().cell.dbbox()
import klayout.db as db
c = bb.center(); s = min(bb.width(), bb.height()) * 0.18
lv.zoom_box(db.DBox(c.x - s, c.y - s, c.x + s, c.y + s))
lv.save_image(out + '/layout_zoom.png', 1600, 1600)
m = json.load(open(run + '/final/metrics.json'))
keep = {k: v for k, v in m.items() if any(t in k for t in ['instance__count', 'die__bbox', 'die__area', 'core__area', 'utilization',
        'timing__setup__ws', 'timing__hold__ws', 'timing__setup_vio__count', 'timing__hold_vio__count', 'drc_error', 'lvs_error',
        'power__total', 'route__wirelength', 'antenna__violating', 'xor_difference', 'max_slew_violation__count', 'max_cap_violation__count',
        'clock__skew', 'stdcell__area', 'io__count', 'flow__errors', 'flow__warnings'])}
json.dump(keep, open(out + '/metricas_resumen.json', 'w'), indent=1)
print(json.dumps(keep, indent=1)[:4000])
shutil.copy(gds, out); shutil.copy(run + '/final/metrics.json', out)
for f in ['flow.log', 'warning.log', 'resolved.json']:
    if os.path.exists(run + '/' + f): shutil.copy(run + '/' + f, out)
for d in sorted(glob.glob(run + '/*/')):
    for r in glob.glob(d + '**/*.rpt', recursive=True) + glob.glob(d + 'reports/*'):
        if os.path.isfile(r) and os.path.getsize(r) < 3_000_000:
            shutil.copy(r, out + '/' + os.path.basename(d.rstrip('/')) + '__' + os.path.basename(r))
for f in glob.glob(run + '/final/*/*'):
    if f.endswith(('.v', '.sdc', '.spef', '.def')) and os.path.getsize(f) < 5_000_000:
        shutil.copy(f, out + '/final_' + os.path.basename(f))
z = '/content/smartpark_openlane_resultados.zip'
with zipfile.ZipFile(z, 'w', zipfile.ZIP_DEFLATED) as zf:
    for f in os.listdir(out): zf.write(out + '/' + f, 'openlane_sky130/' + f)
print('ZIP', os.path.getsize(z) // 1024, 'KB', len(os.listdir(out)), 'archivos')
from IPython.display import Image, display
display(Image(out + '/layout_smartpark.png', width=600))
