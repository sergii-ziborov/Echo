"""Blender render driver for the stand-alone short. See docs/santa/story/README.md."""
import sys, argparse, time
from pathlib import Path

here=Path(__file__).resolve().parent
base=here.parents[1]
cli=argparse.ArgumentParser()
cli.add_argument('shot',choices=['tilly','watch','flight'])
cli.add_argument('--times',type=float,nargs='+')
cli.add_argument('--width',type=int,default=648)
cli.add_argument('--fps',type=int,default=12)
cli.add_argument('--samples',type=int,default=5)
cli.add_argument('--cpu',action='store_true')
cli.add_argument('--fast',action='store_true')
cli.add_argument('--start',type=int,default=0)
cli.add_argument('--end',type=int,default=9999)
cli.add_argument('--out',type=str,default='')
opts=cli.parse_args(sys.argv[sys.argv.index('--')+1:])
out=base/(opts.out or ('build/story/'+opts.shot))
out.mkdir(exist_ok=True, parents=True)
sys.argv.append('story')
def include(path):
    globals()['__file__']=str(path)
    exec(compile(path.read_text(),str(path),'exec'),globals())
include(here.parent/'art/winter.py')
include(here.parent/'art/miniatures.py')
s.render.resolution_percentage=100
s.render.resolution_x=opts.width
s.render.resolution_y=round(opts.width*16/9)
s.render.image_settings.file_format='PNG'
s.render.image_settings.color_mode='RGB'
s.render.image_settings.compression=15
s.render.film_transparent=False
s.render.use_persistent_data=True
s.render.fps=opts.fps
s.cycles.samples=opts.samples
s.cycles.use_denoising=True
s.cycles.max_bounces=3
s.cycles.diffuse_bounces=1
s.cycles.glossy_bounces=2
s.cycles.use_animated_seed=False
if opts.fast:
    s.cycles.denoising_prefilter='NONE'
    if hasattr(s.cycles,'denoising_quality'):s.cycles.denoising_quality='FAST'
    s.cycles.max_bounces=2
if not opts.cpu:
    prefs=b.context.preferences.addons['cycles'].preferences
    try:
        prefs.compute_device_type='METAL'
        prefs.refresh_devices()
        for d in prefs.devices:d.use=(d.type=='METAL')
        if any(d.use for d in prefs.devices): s.cycles.device='GPU'
    except (AttributeError,TypeError):pass
include(here/(opts.shot+'.py'))
def take_shot(timecode,file):
    timer=time.monotonic()
    pose(timecode)
    b.context.view_layer.update()
    s.render.filepath=str(out/file)
    b.ops.render.render(write_still=True)
    print('EXPOSED',file,round(time.monotonic()-timer,2),flush=True)
if opts.times:
    for u in opts.times:
        take_shot(u,'still-%g.png'%u)
else:
    count=round(dict(tilly=5,watch=5,flight=7)[opts.shot]*opts.fps)
    for f in range(opts.start,min(opts.end,count)):
        take_shot(f/opts.fps,'frame-%04d.png'%f)
