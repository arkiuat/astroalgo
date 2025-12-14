#!/usr/bin/env raku
# interpolation routine, suitable for library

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


=begin comment
we have 
a list of quantities y which are each a function of 
equidistant values of parameter x

we want to determine a y for an x intermediate between two of the
equidistant values; we choose three to five values from our list
such that the middle value corresponds to a tabular x that is
closest to our x

we need to provide the interpolating factor as an argument to
sub interpolate, along with the list of three to five values

call the interpolating factor n
call the middle tabular x as x2

n = x - x2    (in units of the tabular interval)

thus if x is after x2 (between x2 and x3), n > 0
if x preceds x2 (between x1 and x2), n < 0

if y2 has been correctly chosen, then n will be between -0.5 and +0.5
although the sub should work within a range of -1 to +1

=end comment
