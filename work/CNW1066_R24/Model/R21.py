# Side lights only, not the end doors or the high windshields. Keep runner,
# rubber, corner radii, lock stile, screw and rail sections at original size.
# Photo estimate from C&NW 1068/1080/1081, not measured on 1066.
sash_width,sash_height=(1.210,.775) if rev>=21 else (1.538,.970)
light_pitch=(sash_width+.022)/2
sash_z=3.611-sash_height/2
sill_delta=.970-sash_height
