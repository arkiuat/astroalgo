#!/usr/bin/env raku
# interpolation routines -- turn into a module later

#| Do we really need the strict return-type constraint? Once we
#| implement precision tracking, probably not, and I think the
#| strict constraint (or rather, the assigned-to array needed to
#| enforce it) disrupts the possibility of lazy evaluation. Might 

#| these two correspond to formula 3.1 in Meeus 1998
sub  first-diffs( Rat @y --> Array[Rat] ) {
	my Rat @d = @y.rotor( 2 => -1 ).map({ .[1] - .[0] })
}
sub second-diffs( Rat @y --> Array[Rat] ) { 
	my Rat @d = first-diffs(first-diffs(@y)) 
}

sub aplusb(@val) {
	[+] first-diffs(@val)
}

#| corresponds to formula 3.3 in Meeus 1998
sub interpolate3($factor, @val) {
	# need to error-check: make sure @val.elems == 3
	my $nc = $factor * second-diffs(@val)[0];
	@val[1] + ($factor / 2) * (aplusb(@val) + $nc);
}

my Rat @data3_2 = 0.884226, 0.877366, 0.870531;  #= 3.2 in Meeus 1998
# p. 24, values above are Mars-Earth distances, in AU, for Nov 7, 8, & 9.
# We want Nov 8 4:21 TT
# so 4.35/24 is our factor

# interpolate3(4.35/24, @data);
# gives us 0.87612530127
# Meeus p. 25 gives 0.876125
#
# WE NEED TO HANDLE SIGNIFICANT FIGURES CORRECTLY before we can
# go throw this at tests.
#
# but our interpolate function seems to be working

#| corresponds to formula 3.3 in Meeus 1998
sub extremum-value(@val) {
	# need to error-check: make sure @val.elems == 3
	$val[1] - aplusb(@val)**2 / (8 * second-diffs(@val)[0]);
}

#| corresponds to formula 3.4 in Meeus 1998
sub extremum-argument(@val) {
	# need to error-check: make sure @val.elems == 3
	- aplusb(@val) / (2 * second-diffs(@val)[0])
}

my Rat @data3_5 = 1.3814294, 1.3812213, 1.3812453;  
# p. 25, values are Sun-Mars distances in AU, for May 12, 16, & 20.
# We want time of passage through perihelion, and distance at
# perihelion.
#


# LET'S FIGURE OUT HOW TO HANDLE SIGNIFICANT FIGURES CORRECTLY 
# probably going to need to write a Math::Precision module
