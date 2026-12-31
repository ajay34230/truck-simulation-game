cd ~/g3; python3 -c "
import sys,importlib; import retex,specs
from concurrent.futures import ProcessPoolExecutor
def f(n): retex.run(n,specs.S[n])
if __name__=='__main__':
    with ProcessPoolExecutor(4) as e: list(e.map(f,sys.argv[1:]))
" $(for a in "$@"; do echo ${a%%:*}; done); cd gd
SKY=${SKY:-qwantani_noon_puresky_2k}
xvfb-run -a -s "-screen 0 1280x800x24" ~/.local/bin/godot --path . --rendering-driver opengl3 --resolution 1280x800 --script res://shot.gd -- /root/g3/sky.png ../shots "$@" 2>&1 | grep -iE "shader|error" | grep -vE "ALSA|status|is_inside|look_at" | head
