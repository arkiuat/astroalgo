#!/usr/bin/env raku
# demonstrate the effects of rounding on the Num datatype
# (not applicable to Rat)

my Num $x = 1e0 / 3e0;
for (^27) {
	$x = (9 * $x + 1) * $x - 1;
	printf "%3d %39.17f\n", $_, $x;
}

