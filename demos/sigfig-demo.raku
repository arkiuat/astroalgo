#!/usr/bin/env raku
# determine the number of significant bits in the mantissa of
# the default floating-point data type 

my Num ($x, $j) = 2e0, 0e0;

while $x + 1 != $x {
	$x *= 2;
	$j++;
}
printf "%d   %d\n", $j, $j * 0.30103;

=begin comment
this yields 52 bits, 15 decimal digits, which is within one of
the specifications for an IEEE-754 binary float64 
(53 bits, ~15.95 decimal digits)

however:

%> π * 10 ** 15
3.141592653589793e+15
%> (π * 10 ** 15).chars
21

The float string contains .e+15, five chars that are not sig figs, 
so we have 21 - 5 == 16

%> π * 10 ** 14
314159265358979.3
%> (π * 10 ** 14).chars
17

The rat string only a single char that is not a sig fig, so 
17 - 1 == 16.

So it looks as if we're actually getting the full 16 decimal digits 
(with a teensy bit of noise in the final digit, as is proper)

=end comment
