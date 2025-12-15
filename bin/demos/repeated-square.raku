#!/usr/bin/env raku
# demonstrate the effects of rounding on the Num datatype
# (not applicable to Rat)

#my Num $x = 1.0000001e0; 
my $x = FatRat.new: 1.0000001, 1; 
for ^27 {
	$x = $x * $x;
	printf "%3d %39.16f\n", $_+1, $x 
}


# gives same result with both 
# $x = $x * $x
# and
# $x = $x ** 2
# namely
# 674530.4755217875
# 674530.4755217875
# and all zeroes after that last sig fig
#
# Meeus gives 674_530.4707, 
# so we're getting at least 26 bits of noise there
#
# the 55 at the beginning of the noise exactly matches the two
# "best" examples Meeus gives
#
#
# However, if we change the Num to a Rat and drop the e0
# it doesn't fix it, because the squaring (by either method)
# immediately promotes the Rat to a Num
#
# oddly, switching to Real gives us worse results (we lose a sig
# fig or two of accuracy)
# 674530.4705008573
#
# *maybe* FatRat would fix this, but how long and how much
# memory?  Well, no, FatRat fails with a mysterious type
# mismatch error.
