# shoot.sh list [w h]: three at a time
cd ~/g3/gd; split -n r/3 -d $1 /tmp/shl_$$_
for f in /tmp/shl_$$_*; do [ -s $f ] && xvfb-run -a -s "-screen 0 ${2:-560}x${3:-420}x24" ~/.local/bin/godot --path . --rendering-driver opengl3 --resolution ${2:-560}x${3:-420} --script res://contact.gd -- /root/g3/sky.png $f 2>&1 | grep -E "SCRIPT ERROR|SHADER ERROR" | head -3 & done; wait
