#!/usr/bin/env raku
# interpolation routine

sub first-diffs(Rat @y) {
	my Rat @d = @y.rotor( 2 => -1 ).map({ .[1] - .[0] })
}

sub second-diffs(Rat @y) { 
	my Rat @d = first-diffs(first-diffs(@y)) 
}

sub interpolate3($factor, @val) {
	# need to error-check: make sure @val.elems == 3
	my $ab = [+] first-diffs(@val);
	my $nc = $factor * second-diffs(@val)[0];
	@val[1] + ($factor / 2) * ($ab + $nc);
}

my Rat @data = 0.884226, 0.877366, 0.870531; 

# p. 25, values above are for Nov 7, 8, & 9. We want Nov 8 4:21 TT
# so 4.35/24 is our factor

# interpolate3(4.35/24, @data);
# gives us 0.87612530127
# Meeus p. 25 gives 0.876125
#
# WE NEED TO HANDLE SIGNIFICANT FIGURES CORRECTLY before we can
# go throw this at tests.
#
# but our interpolate function seems to be working

# LET'S FIGURE OUT HOW TO HANDLE SIGNIFICANT FIGURES CORRECTLY 
# BEFORE WE WRITE sub interpolate5
#
