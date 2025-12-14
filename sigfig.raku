#!/usr/bin/env raku
# sigfig routines -- turn into a module or class later

my Rat @data = 0.884226, 0.877366, 0.870531; 

# interpolate3(4.35/24, @data);
# gives us 0.87612530127
# Meeus p. 25 gives 0.876125
#
# WE NEED TO HANDLE SIGNIFICANT FIGURES CORRECTLY before we can
# go throw this at tests.

# LET'S FIGURE OUT HOW TO HANDLE SIGNIFICANT FIGURES CORRECTLY 
# BEFORE WE WRITE sub interpolate5

=begin comment
see also initial discussion at 
https://irclogs.raku.org/raku/2025-12-14.html

DEFINITION AND RULES

We always treat all input data as if it were a measured quantity; 
think about whether there would ever be any exceptions to this, and
how to handle them if so.

def: on INPUT, sig figs begin with the first digit that is not a
zero, and end with the last reported digit (we always assume that
false precision has been eliminated from input data; this is the
user's responsibility).  We also assume that the last reported
digit in each datum contains some but not all noise.  (Question:
are there situations in which we need to input significant leading
zeroes?  If so, change this input definition accordingly.)

def: on OUTPUT, only digits that are considered exact (with a
single final digit that contains some but not all noise) are
produced, INCLUDING any trailing zeros that are considered exact.
(again, consider the possibility of needing significant leading
zeros, as in the reflong format--rktcal's "reference longitude")

rule 1: when adding/subtracting two or more measured quantities,
the result has the same number of digits after the radix point in
the mantissa as the operand with the lowest precision (fewest
sigfigs).  Note that we are NOT counting sig figs in the result
here, but only digits after the radix point in the mantissa.
A LESS AMBIGUOUS STATEMENT: determine the place value of
least-significant bit of the operand for which this has a higher
(or equal) place value than in any of the other operands.  Then
that is the place value of the least-signficant bit of the result
you report.

rule 2: when multiplying/dividing, the result has the same number
of sigfigs as the operand with the lowest precision (fewest sigfigs).
(That is, total precision of the result is the same as total precision
of the least precise input.)

rule 3: when rounding final results to the correct precision, if
the final digitis 5 and needs to be rounded off, we always round
toward even.  This will need to be implemented as a special rounding
function, because I don't think Raku does this; furthermore, the
rounding of final 5 will need to be configurable, because some
people going to want to assume that 5 is always rounded up.

we need to have a class that can take Rat, Int, or Num values and tracks
precision on input (.new) and output (.gist etc), so that we can
overload + - * / and any other operators of interest (as well as adding another multi to the .round method)

In this class, we only do rounding in .gist and other output
methods.  No rounding is ever applied to internally stored data.
(Basically, anything requiring rounding back to actually significant
digits during an internal calculation is outside of our scope:
users of our module can implement by inserting an I/O cycle as
part of the computation.) Also and furthermore, Kahan quotes the
following "During all intermediate computations carry at least
somewhat more than twice as many sig.  digits as have been stored
in the data and are desired from the results." and says "This
recipe protects against embarrassment due to roundoff except in
direly pathological cases." So my specification of no internal
intermediate rounding should be nice and safe for anyone who is
starting with no more than 6 or 7 significant decimal digits (since
15 to 17 decimals is the max that f64 AKA double-precision, the
standard Raku Num format, supports), or a lot more than that if
purely Rat/FatRat math can be adhered to.

The class needs to track both which bits are significant, and also
from this information, determine what the furthest rightward
significant bit is in additions and subtractions.

Note some special notations: 500.0 would indicate four significant
digits, and 500 (by default interpretation) only 1, so 500.  is
allowed to show three (not four) significant digits.  But how do
we show 500 with two significant digits?  For unambiguous input
and output, we need to repurpose scientific notation, which Raku
normally restricts to Num (float) literals.  We need to use strings
with our own scientific notation to accurate convey precision
information, but which strings are not invariably treated as NumStr,
but read in as Rat or Int whenever that is possible (i.  e.  always
read into narrowest type).



So FIRST, let's list all the properties the class needs to support:

1. the ability to indicate that a number is exact (which we treat as a 
   infinite precision so that it doesn't drag down the precision of a result).
2. an internal representation similar to scientific notation, but also able 
   to represent Rat and Int as well as Num.
3. so we need a significand/mantissa field, an exponent field, a boolean 
   exactness flag, and a type field (enum Int, Rat, Num) 


SECOND, things the class should NOT try to do:
1. prevent naked numbers.  If you do a purely dimensionless
   treatment of precision (which really has nothing to do with
   units), it can be used in a wider variety of applications that
   roll their own naked-number prevention...
2. do error-tracking; just maintain stated precision
3. handle complex numbers. Any such would be built on top of this.
4. 
=end comment
