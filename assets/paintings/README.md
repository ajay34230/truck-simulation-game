# Paintings for the sides of traffic vehicles

1. One flat design per PNG, seen straight from the side, filling the whole picture. No truck, wheels,
   windows, shadow or background. Trucks, vans and tankers 2048 x 1024, buses and long trailers 3072 x 1024,
   an optional back 1024 x 1024. Transparent parts show the paint colour. No real brands or logos.
2. Make a sheet from it, named like the vehicle and a number from 1 to 8:
   `python3 tools/make_painting.py assets/paintings/city_bus_1.png side.png --back back.png --shape 3.5`
3. The game finds it by itself. About half of the vehicles of that kind carry a painting.

`--shape` by vehicle: box_truck_small 1.9, garbage_truck 1.4, mini_truck_yellow 2.0, mini_truck_orange 2.1,
tractor_cane_trailer 2.5, water_tanker_small 2.6, city_bus 3.5. Import with mipmaps and VRAM compression.

The sheets box_truck_small_1 to 14 and city_bus_1 to 4 are made by `tools/make_own_pictures.py` from the pictures on branch main.
