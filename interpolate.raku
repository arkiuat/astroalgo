#!/usr/bin/env raku
# interpolation routines -- turn into a module later

# My first version had a lot strict type-checking for Rat,
# but these will pretty much produce Rat when fed Rat, and 
# Rat is mostly what we'll be feeding them. We can add that
# back later if needed, but to do strict return-type checking,
# we have to return an array, and that would interfere with
# laziness which might come in handy someday.

# LET'S FIGURE OUT HOW TO HANDLE SIGNIFICANT FIGURES CORRECTLY 

#| these two correspond to formula 3.1 in Meeus 1998
sub  first-diffs( @y --> List ) {
	|@y.rotor( 2 => -1 ).map({ .[1] - .[0] })
}
sub second-diffs( @y --> List ) { 
	first-diffs(first-diffs(@y)) 
}

#| just a small factor, but shows up a lot
sub aplusb(@val) { [+] first-diffs(@val) }

#| corresponds to formula 3.3 in Meeus 1998
sub interpolate3($factor, @val) {
	# need to error-check: make sure @val.elems == 3
	my $nc = $factor * second-diffs(@val)[0];
	@val[1] + ($factor / 2) * (aplusb(@val) + $nc);
}

#| corresponds to formula 3.3 in Meeus 1998
sub extremum-value3(@val) {
	# need to error-check: make sure @val.elems == 3
	@val[1] - aplusb(@val)**2 / (8 * second-diffs(@val)[0]);
}

#| corresponds to formula 3.4 in Meeus 1998
sub extremum-argument3(@val) {
	# need to error-check: make sure @val.elems == 3
	- aplusb(@val) / (2 * second-diffs(@val)[0])
}



###
# put the following bits in /t as .rakutest files
###
.say for ' ', "test interpolate3";

#| p. 24, values are Mars-Earth distances, in AU, for Nov 7, 8, & 9.
my Rat @data3_2 = 0.884226, 0.877366, 0.870531;  #= 3.2 in Meeus 1998
say interpolate3(4.35/24, @data3_2);


=begin comment
We want Nov 8 4:21 TT, so 4.35/24 is our factor
Meeus p. 25 gives     0.876125
the above code prints 0.87612530127

WE NEED TO HANDLE SIGNIFICANT FIGURES CORRECTLY before we can go
throw this at tests but our interpolate function seems to be working
=end comment



.say for ' ', "test extremum-value3 and extremum-argument3";

#| p. 25, values are Sun-Mars distances in AU, for May 12, 16, & 20.
my Rat @data3_5 = 1.3814294, 1.3812213, 1.3812453;  
.say for extremum-value3(@data3_5), extremum-argument3(@data3_5);


=begin comment
We want time of passage through perihelion, and distance at perihelion.
Meeus p. 25 gives 1.3812030       and 0.39660
  above output is 1.3812030466555 and 0.396596; 

AGAIN, we need proper sigfig handling, but the basic implementation
seems to work.

=end comment

