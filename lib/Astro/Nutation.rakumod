unit module Astro::Nutation:ver<0.1.0>:auth<codeberg:arkiuat>:api<0>;
use Math::Angle;
use Math::Horner;
=begin comment
Ch 22,  Nutation and the Obliquity of the Earth (Meeus 1998)
functions for computing Earth's mean obliquity,
                        nutation in obliquity, and
                        nutation in (ecliptical) longitude

Time is in ET Julian-centuries from epoch J2000.0 throughout, namely
(JDE - 2451545)/36525, JDE being Julian days in ET (UT1 + ΔT). When
a formula calls for Julian-millennia (or even myriennia), we use Julian
centuries as the arg and make the adjustment (/=10 or /=100) internally
to the function implementing the formula.
=end comment

########
#
#       ε : Earth's true obliquity

#| both of these two stem from an unnumbered formula, bottom of p 147

#| this is the full-precision version
sub earth-obliquity-true( $jc --> Math::Angle ) is export {
        earth-obliquity-mean($jc) + nutation-in-obliquity($jc)
}

#| earth-obliquity-true-cubic is less precise: use only when resource-limited
sub earth-obliquity-true-cubic( $jc --> Math::Angle ) is export {
        earth-obliquity-mean-cubic($jc) + nutation-in-obliquity-linear($jc)
}

########
#
#       ε-sub-0 : Earth's mean obliquity
#

#| Meeus gives this constant as :23deg :26min :sec(21.448) both in 22.2
#| and 22.3 (p 147), but we need uniform units to use the Horner polynom
#| functions, and all the other coefficients are in arcseconds
#
# constant MEAN-OBLIQUITY-BASIS = Math::Angle.new( :sec(84381.448) );
constant MEAN-OBLIQUITY-BASIS = 84381.448; # raw arcseconds

#| earth-obliquity-mean-cubic (22.2, p 147) The IAU's fomula for ε-sub-0
#| The error reaches 1 arcsecond over 2000 years, and 10 arcseconds
#| over 4000 years. Prefer earth-obliquity-mean() for better accuracy;
#| use this one only if resource-limited.
sub earth-obliquity-mean-cubic( $jc, :$force = False
--> Math::Angle ) is export {
        if $jc.abs > 40 {               # inaccuracy > 10 arcsec
                fail 'use earth-obliquity-mean instead'unless $force;
                warn 'earth-obliquity-mean-cubic will be very imprecise'
        }
        elsif $jc.abs > 20 {            # inaccuracy > 1 arcsec
                warn 'earth-obliquity-mean-cubic too imprecise'unless $force;
        }
        Math::Angle.new( :sec( hcubic($jc,
                                      MEAN-OBLIQUITY-BASIS,
                                     -46.8150,
                                      0.00059,
                                      0.001813
        ) ) )
}

#| Lasker's mean-obliquity formula (22.3 in Meeus) is a polynomial of degree 10
#| and gives full precision of 
sub earth-obliquity-mean( $jc, :$force = False
--> Math::Angle ) is export {
        if $jc.abs > 100 {           #= inaccuracy > 2 arcsec
                fail 'earth-obliquity-mean will be meaningless' unless $force;
                warn 'earth-obliquity-mean will be inaccurate'
        }
        my $jmyr = $jc / 100;  #= arg to Lasker's is myriannums, not centuries
        Math::Angle.new( :sec( h10polynom($jmyr,
                                          MEAN-OBLIQUITY-BASIS,
                                         -4890.93,
                                         -1.55,
                                       1999.25,
                                        -51.38,
                                       -249.67,
                                        -39.05,
                                          7.12,
                                         27.87,
                                          5.79,
                                          2.45
        ) ) )
}

########################################################
#
#       Δψ  nutation in longitude
#       Δε  nutation in obliquity
#

=begin comment

First version:  1980 IAU Theory of Nutation

First we implement the precise nutation according to the 1980 IAU
theory, which gives coefficients in units of 100 microarcseconds
(0.0001", which I think is half a nanoradian?  80 picoturns?), so
presumably the results are to some degree of accuracy where this
would not represent false precision.

Δψ (nutation in longitude) is a sum of 106 sines of which Meeus
omits all but the 63 most significant.

Δε (nutation in obliquity) is a sum of 106 cosines of which Meeus
omits all but the 38 most significant.

The terms Meeus omits are those with coefficient smaller than 300
microarcseconds (1.5 nrad? 200 picoturns?). So if you run into
performance issues, try omitting these also.

The *argument* of each trigfxn is a linear combination of D, M,
Mp, F, & Ω. We obtain these five quantities from the five functions
immediately following this long comment, and construct the linear
combination using the first five coefficients (indices 0 through
4) from each row of the table that follow the five subs. (Note:
these first five elements in each rows are coefficients of the
components of the argument to the trigfxn, not coefficients of the
trigfxns themselves.)

The *coefficient* of each trigfxn is a linear polynomial (literally,
as in not quadratic, cubic, etc) in T (Julian centuries of TD from
J2000.0). For the sines (making up Δψ), each coefficient-of-the-trigfx
is constructed from T using the item at index 6 as the multiplier
of T and the item at index 5 as a constant term added to that
result; for the cosines (making up Δε), the same but indices 8 & 7
respectively. In our implementation we construct the coefficient of
the trigfxn as:
  hlinear($T, |@coeff[5..6])
  hlinear($T, |@coeff[7..8])
where @coeff is a single row of the table.

=end comment

#| Where similarities obtain between the functions here and
#| similarly named ones in Astro::Moon, the content of the
#| Astro::Moon one (which is usually more detailed) is copied in
#| a comment below for comparison.

#| D : mean elongation (p 144, Moon-Sun angle); similar to cubic terms of
#| Astro::Moon::moon-sun-mean, which is quartic, shown here:
# norm-deg(hquartic(
#               $jc, 297.8501921, 445267.1114034, -0.0018819, 1/545868,
# -1/113065000))
sub moon-sun-mean( $jc --> Math::Angle ) {
        Math::Angle.new( :deg( hcubic(
                $jc, 297.85036,   445267.111480,  -0.0019142, 1/189474
        ) ) )
}

#| M : Sun's mean anomaly (p 144, Earth-perihelion angle); similar to
#| Astro::Moon::earth-perihelion-mean, shown here:
# norm-deg(hcubic(
#               $jc, 357.5291092, 35999.0502909, -0.0001536, 1/24490000) )
sub earth-perihelion-mean( $jc --> Math::Angle ) {
        Math::Angle.new( :deg( hcubic(
                $jc, 357.52772,   35999.050340,  -0.0001603, 1/300000
        ) ) )
}

#| M′ : Moon's mean anomaly (p 144, Moon-perigee angle); similar to cubic
#| terms of Astro::Moon::moon-perigee-mean, which is quartic, shown here:
# norm-deg(hquartic(
#               $jc, 134.9633694, 477198.8675055, 0.0087414, 1/69699,
# -1/14712000))
sub moon-perigee-mean( $jc --> Math::Angle ) {
        Math::Angle.new( :deg( hcubic(
                $jc, 134.96298,   477198.867398,  0.0086972, 1/56250
        ) ) )
}

#| F : argument of latitude (p 144, Moon-node angle); similar to cubic terms
#| of Astro::Moon::moon-node-mean, which is quartic, shown here:
# norm-deg(hquartic(
#               $jc, 93.2720950, 483202.0175233, -0.0036539, -1/3256000,
# 1/863310000))
sub moon-node-mean( $jc --> Math::Angle ) {
        Math::Angle.new( :deg( hcubic(
                $jc, 93.27191,   483202.017538,  -0.0036825,  1/327270
        ) ) )
}

#| Ω : longitude of Moon's ascending node per mean equinox, p 144
#| should this be renamed node-longitude-mean?
sub node-longitude( $jc --> Math::Angle ) {
        Math::Angle.new( :deg( hcubic(
                $jc, 125.04452,   -1934.136261, 0.0020708, 1/450000
        ) ) )
}

# the long list of constants for these (@coeffs_nut1980) is taken from
# https://astrogreg.com/snippets/nutation1980/nutation1980.html

=begin comment
Here the coefficients are presented in the same order as in the
"Explanatory Supplement to the Astronomical Almanac 1992", which
is the same order used in NASA's SPICE library, and IAU's SOFA.

There are nine coefficients in each row, and these are (by index):
0 - 4 multipliers for D, M, M', F, and Ω  respectively
5 - 6 coefficients of the sine of the argument (Δψ)
7 - 8 coefficients of the cosine of the argument (Δε)

as explained above. The functions for the five quantities (mean
elongation, mean anomaly of Sun and Moon, argument of latitude,
and longitude of node) are defined above, immediately after that
explanation.

To compute with these, they should be sorted from least significant to
most significant, then accumulated in that order to prevent floating
point rounding.

NOTE that pymeeus splits these into three different tables, one of
coefficients for the arguments, a second of coefficients of the sines,
and a third for coefficients of the cosines. I think that makes more
sense, maybe? On the other hands it decouples things which perhaps
ought to remain attached to one another.
=end comment

#| Table 3.222.1 (presumably of ESAA 1992: Table 22.A, pp 144-5,
#| Meeus 1998 is an abridgement of this)
#|
#| (I believe the above remark about sorting indicates that we
#| are to sort the resulting sines & cosines by their absolute
#| values, and add them (the actual terms, not their absolute
#| values) up in order from closest-to-zero to furthest-from-zero.
#| I'm not certain that the computation can be entirely contained
#| in Rat, nor that FatRat wouldn't make it impossibly cumbersome,
#| but one might experiment with those possibilities later. If
#| either of those works, however, either one would obviate the
#| concern about float rounding.)
#|
#| The coefficent of each trigfxn is a linear polynomial of T,
#| that is, hlinear($T, |@coeff[5..6]) for the sines, and the
#| same but with indicies 7..8 for the cosines. The coefficients
#| are given in units of 100 microarcseconds (0.0001").
#|
#         coeffs IN arg of sin/cos        coeffs OF sin/cos
# multi-                                  sin           cos
# plier    D    M    Mp   F    Ω        1     T        1   T    # 1 = constant
#
# index    0    1    2    3    4        5     6        7   8
=begin comment
I'm reorganizing this into three tables.
=end comment

#         coeffs IN arg of sin/cos
# multi-
# plier    D    M    Mp   F    Ω
#
# index    0    1    2    3    4
my constant @ARG_COEFFS_NUT = [
        [  0,   0,   0,   0,   1  ],
        [  0,   0,   0,   0,   2  ],
        [ -2,   0,   2,   0,   1  ],
        [  2,   0,  -2,   0,   0  ],
        [ -2,   0,   2,   0,   2  ],
        [  1,  -1,   0,  -1,   0  ],
        [  0,  -2,   2,  -2,   1  ],
        [  2,   0,  -2,   0,   1  ],
        [  0,   0,   2,  -2,   2  ],
        [  0,   1,   0,   0,   0  ],
        [  0,   1,   2,  -2,   2  ],
        [  0,  -1,   2,  -2,   2  ],
        [  0,   0,   2,  -2,   1  ],
        [  2,   0,   0,  -2,   0  ],
        [  0,   0,   2,  -2,   0  ],
        [  0,   2,   0,   0,   0  ],
        [  0,   1,   0,   0,   1  ],
        [  0,   2,   2,  -2,   2  ],
        [  0,  -1,   0,   0,   1  ],
        [ -2,   0,   0,   2,   1  ],
        [  0,  -1,   2,  -2,   1  ],
        [  2,   0,   0,  -2,   1  ],
        [  0,   1,   2,  -2,   1  ],
        [  1,   0,   0,  -1,   0  ],
        [  2,   1,   0,  -2,   0  ],
        [  0,   0,  -2,   2,   1  ],
        [  0,   1,  -2,   2,   0  ],
        [  0,   1,   0,   0,   2  ],
        [ -1,   0,   0,   1,   1  ],
        [  0,   1,   2,  -2,   0  ],
        [  0,   0,   2,   0,   2  ],
        [  1,   0,   0,   0,   0  ],
        [  0,   0,   2,   0,   1  ],
        [  1,   0,   2,   0,   2  ],
        [  1,   0,   0,  -2,   0  ],
        [ -1,   0,   2,   0,   2  ],
        [  0,   0,   0,   2,   0  ],
        [  1,   0,   0,   0,   1  ],
        [ -1,   0,   0,   0,   1  ],
        [ -1,   0,   2,   2,   2  ],
        [  1,   0,   2,   0,   1  ],
        [  0,   0,   2,   2,   2  ],
        [  2,   0,   0,   0,   0  ],
        [  1,   0,   2,  -2,   2  ],
        [  2,   0,   2,   0,   2  ],
        [  0,   0,   2,   0,   0  ],
        [ -1,   0,   2,   0,   1  ],
        [ -1,   0,   0,   2,   1  ],
        [  1,   0,   0,  -2,   1  ],
        [ -1,   0,   2,   2,   1  ],
        [  1,   1,   0,  -2,   0  ],
        [  0,   1,   2,   0,   2  ],
        [  0,  -1,   2,   0,   2  ],
        [  1,   0,   2,   2,   2  ],
        [  1,   0,   0,   2,   0  ],
        [  2,   0,   2,  -2,   2  ],
        [  0,   0,   0,   2,   1  ],
        [  0,   0,   2,   2,   1  ],
        [  1,   0,   2,  -2,   1  ],
        [  0,   0,   0,  -2,   1  ],
        [  1,  -1,   0,   0,   0  ],
        [  2,   0,   2,   0,   1  ],
        [  0,   1,   0,  -2,   0  ],
        [  1,   0,  -2,   0,   0  ],
        [  0,   0,   0,   1,   0  ],
        [  1,   1,   0,   0,   0  ],
        [  1,   0,   2,   0,   0  ],
        [  1,  -1,   2,   0,   2  ],
        [ -1,  -1,   2,   2,   2  ],
        [ -2,   0,   0,   0,   1  ],
        [  3,   0,   2,   0,   2  ],
        [  0,  -1,   2,   2,   2  ],
        [  1,   1,   2,   0,   2  ],
        [ -1,   0,   2,  -2,   1  ],
        [  2,   0,   0,   0,   1  ],
        [  1,   0,   0,   0,   2  ],
        [  3,   0,   0,   0,   0  ],
        [  0,   0,   2,   1,   2  ],
        [ -1,   0,   0,   0,   2  ],
        [  1,   0,   0,  -4,   0  ],
        [ -2,   0,   2,   2,   2  ],
        [ -1,   0,   2,   4,   2  ],
        [  2,   0,   0,  -4,   0  ],
        [  1,   1,   2,  -2,   2  ],
        [  1,   0,   2,   2,   1  ],
        [ -2,   0,   2,   4,   2  ],
        [ -1,   0,   4,   0,   2  ],
        [  1,  -1,   0,  -2,   0  ],
        [  2,   0,   2,  -2,   1  ],
        [  2,   0,   2,   2,   2  ],
        [  1,   0,   0,   2,   1  ],
        [  0,   0,   4,  -2,   2  ],
        [  3,   0,   2,  -2,   2  ],
        [  1,   0,   2,  -2,   0  ],
        [  0,   1,   2,   0,   1  ],
        [ -1,  -1,   0,   2,   1  ],
        [  0,   0,  -2,   0,   1  ],
        [  0,   0,   2,  -1,   2  ],
        [  0,   1,   0,   2,   0  ],
        [  1,   0,  -2,  -2,   0  ],
        [  0,  -1,   2,   0,   1  ],
        [  1,   1,   0,  -2,   1  ],
        [  1,   0,  -2,   2,   0  ],
        [  2,   0,   0,   2,   0  ],
        [  0,   0,   2,   4,   2  ],
        [  0,   1,   0,   1,   0  ],
];

#       constant     coeff-of-T
my constant @SIN_COEFFS_NUT = [
        [  -171996, -174.2  ],
        [     2062,    0.2  ],
        [       46,    0    ],
        [       11,    0    ],
        [       -3,    0    ],
        [       -3,    0    ],
        [       -2,    0    ],
        [        1,    0    ],
        [   -13187,   -1.6  ],
        [     1426,   -3.4  ],
        [     -517,    1.2  ],
        [      217,   -0.5  ],
        [      129,    0.1  ],
        [       48,    0    ],
        [      -22,    0    ],
        [       17,   -0.1  ],
        [      -15,    0    ],
        [      -16,    0.1  ],
        [      -12,    0    ],
        [       -6,    0    ],
        [       -5,    0    ],
        [        4,    0    ],
        [        4,    0    ],
        [       -4,    0    ],
        [        1,    0    ],
        [        1,    0    ],
        [       -1,    0    ],
        [        1,    0    ],
        [        1,    0    ],
        [       -1,    0    ],
        [    -2274,   -0.2  ],
        [      712,    0.1  ],
        [     -386,   -0.4  ],
        [     -301,    0    ],
        [     -158,    0    ],
        [      123,    0    ],
        [       63,    0    ],
        [       63,    0.1  ],
        [      -58,   -0.1  ],
        [      -59,    0    ],
        [      -51,    0    ],
        [      -38,    0    ],
        [       29,    0    ],
        [       29,    0    ],
        [      -31,    0    ],
        [       26,    0    ],
        [       21,    0    ],
        [       16,    0    ],
        [      -13,    0    ],
        [      -10,    0    ],
        [       -7,    0    ],
        [        7,    0    ],
        [       -7,    0    ],
        [       -8,    0    ],
        [        6,    0    ],
        [        6,    0    ],
        [       -6,    0    ],
        [       -7,    0    ],
        [        6,    0    ],
        [       -5,    0    ],
        [        5,    0    ],
        [       -5,    0    ],
        [       -4,    0    ],
        [        4,    0    ],
        [       -4,    0    ],
        [       -3,    0    ],
        [        3,    0    ],
        [       -3,    0    ],
        [       -3,    0    ],
        [       -2,    0    ],
        [       -3,    0    ],
        [       -3,    0    ],
        [        2,    0    ],
        [       -2,    0    ],
        [        2,    0    ],
        [       -2,    0    ],
        [        2,    0    ],
        [        2,    0    ],
        [        1,    0    ],
        [       -1,    0    ],
        [        1,    0    ],
        [       -2,    0    ],
        [       -1,    0    ],
        [        1,    0    ],
        [       -1,    0    ],
        [       -1,    0    ],
        [        1,    0    ],
        [        1,    0    ],
        [        1,    0    ],
        [       -1,    0    ],
        [       -1,    0    ],
        [        1,    0    ],
        [        1,    0    ],
        [       -1,    0    ],
        [        1,    0    ],
        [        1,    0    ],
        [       -1,    0    ],
        [       -1,    0    ],
        [       -1,    0    ],
        [       -1,    0    ],
        [       -1,    0    ],
        [       -1,    0    ],
        [       -1,    0    ],
        [        1,    0    ],
        [       -1,    0    ],
        [        1,    0    ],
];

#       constant     coeff-of-T
my constant @COS_COEFFS_NUT = [
        [  92025,  8.9 ],
        [   -895,  0.5 ],
        [    -24,  0   ],
        [      0,  0   ],
        [      1,  0   ],
        [      0,  0   ],
        [      1,  0   ],
        [      0,  0   ],
        [   5736, -3.1 ],
        [     54, -0.1 ],
        [    224, -0.6 ],
        [    -95,  0.3 ],
        [    -70,  0   ],
        [      1,  0   ],
        [      0,  0   ],
        [      0,  0   ],
        [      9,  0   ],
        [      7,  0   ],
        [      6,  0   ],
        [      3,  0   ],
        [      3,  0   ],
        [     -2,  0   ],
        [     -2,  0   ],
        [      0,  0   ],
        [      0,  0   ],
        [      0,  0   ],
        [      0,  0   ],
        [      0,  0   ],
        [      0,  0   ],
        [      0,  0   ],
        [    977, -0.5 ],
        [     -7,  0   ],
        [    200,  0   ],
        [    129, -0.1 ],
        [     -1,  0   ],
        [    -53,  0   ],
        [     -2,  0   ],
        [    -33,  0   ],
        [     32,  0   ],
        [     26,  0   ],
        [     27,  0   ],
        [     16,  0   ],
        [     -1,  0   ],
        [    -12,  0   ],
        [     13,  0   ],
        [     -1,  0   ],
        [    -10,  0   ],
        [     -8,  0   ],
        [      7,  0   ],
        [      5,  0   ],
        [      0,  0   ],
        [     -3,  0   ],
        [      3,  0   ],
        [      3,  0   ],
        [      0,  0   ],
        [     -3,  0   ],
        [      3,  0   ],
        [      3,  0   ],
        [     -3,  0   ],
        [      3,  0   ],
        [      0,  0   ],
        [      3,  0   ],
        [      0,  0   ],
        [      0,  0   ],
        [      0,  0   ],
        [      0,  0   ],
        [      0,  0   ],
        [      1,  0   ],
        [      1,  0   ],
        [      1,  0   ],
        [      1,  0   ],
        [      1,  0   ],
        [     -1,  0   ],
        [      1,  0   ],
        [     -1,  0   ],
        [      1,  0   ],
        [      0,  0   ],
        [     -1,  0   ],
        [     -1,  0   ],
        [      0,  0   ],
        [     -1,  0   ],
        [      1,  0   ],
        [      0,  0   ],
        [     -1,  0   ],
        [      1,  0   ],
        [      1,  0   ],
        [      0,  0   ],
        [      0,  0   ],
        [     -1,  0   ],
        [      0,  0   ],
        [      0,  0   ],
        [      0,  0   ],
        [      0,  0   ],
        [      0,  0   ],
        [      0,  0   ],
        [      0,  0   ],
        [      0,  0   ],
        [      0,  0   ],
        [      0,  0   ],
        [      0,  0   ],
        [      0,  0   ],
        [      0,  0   ],
        [      0,  0   ],
        [      0,  0   ],
        [      0,  0   ],
        [      0,  0   ],
];

sub both-nutations( Real $jc --> List ) is export {
        my $D  = moon-sun-mean( $jc ),            # D, elongation
        my $M  = earth-perihelion-mean( $jc ),    # M, Sun's anomaly
        my $Mp = moon-perigee-mean( $jc ),        # Mp, Moon's anomaly
        my $F  = moon-node-mean( $jc ),           # F, arg of latitude
        my $O  = node-longitude( $jc );           # O, longitude of node
      # these will both need to be wrapped in whatever $cossum
      # and $sinsum are wrapped in below
        Math::Angle.new(:sec( [+] (@COS_COEFFS_NUT Z @ARG_COEFFS_NUT).map({
                        hlinear($jc, |@$_[0])
                      * cos(@$_[1] Z* ($D, $M, $Mp, $F, $O))
        }) / 10000)),   #= Δε
        Math::Angle.new(:sec( [+] (@SIN_COEFFS_NUT Z @ARG_COEFFS_NUT).map({
                        hlinear($jc, |@$_[0])
                      * sin(@$_[1] Z* ($D, $M, $Mp, $F, $O))
        }) / 10000))    #= Δψ
}

#  Δε
sub nutation-in-obliquity( Real $jc --> Math::Angle ) is export {
        my $D  = moon-sun-mean( $jc ),            # D, elongation
        my $M  = earth-perihelion-mean( $jc ),    # M, Sun's anomaly
        my $Mp = moon-perigee-mean( $jc ),        # Mp, Moon's anomaly
        my $F  = moon-node-mean( $jc ),           # F, arg of latitude
        my $O  = node-longitude( $jc );           # O, longitude of node
        my $cossum = 0;
        for @COS_COEFFS_NUT Z @ARG_COEFFS_NUT {
                next unless [+] @$_[0];
                $cossum +=   hlinear($jc, |@$_[0])
                           * cos(@$_[1] Z* ($D, $M, $Mp, $F, $O))
        }
        Math::Angle.new(:sec($cossum / 10000))
}

#  Δψ
sub nutation-in-longitude( Real $jc --> Math::Angle ) is export {
        my $D  = moon-sun-mean( $jc ),            # D, elongation
        my $M  = earth-perihelion-mean( $jc ),    # M, Sun's anomaly
        my $Mp = moon-perigee-mean( $jc ),        # Mp, Moon's anomaly
        my $F  = moon-node-mean( $jc ),           # F, arg of latitude
        my $O  = node-longitude( $jc );           # O, longitude of node
        my $sinsum = 0;
        for @SIN_COEFFS_NUT Z @ARG_COEFFS_NUT {
                next unless [+] @$_[0];
                $sinsum +=   hlinear($jc, |@$_[0])
                           * sin(@$_[1] Z* ($D, $M, $Mp, $F, $O))
        }
        Math::Angle.new(:sec($sinsum / 10000))
}


################################################################################
#
## imprecise nutation, which gives the following accuracy:
#    nutation in longitude (Δψ): 0.5 arcminutes ( 2 microrad, 400 nanoturns)
#    nutation in obliquity (Δε): 0.1 arcminutes ( 500 nanorad, 80 nanoturns)

=begin comment
The following code contains lower-precision versions of functions that
exist elsewhere (i. e. almost duplicates):

Probably should move sun-longitude-mean into Astro::Sun and
distinguish it as Astro::Sun::longitude-mean-linear.
Astro::Sun::longitude-mean (the quintic) is
      Math::Angle.new( :deg( hquintic($jc, 280.4664567, 360007.6982779,
      0.03032028,1/49931,-1/15300,-1/2000000)))

Also should move moon-longitude-mean to Astro::Moon::longitude-mean-linear
Astro::Moon::longitude-mean is
                   norm-deg(hquartic( $jc, 218.3164477, 481267.88123421,
                   -0.0015786, 1/538841, 1/65194000))
=end comment

#| Ω    longitude of Moon's ascending node, measured from mean equinox of date
#|      (less precise version)
#| This comes from p 144 where it says that if an accuracy of half an
#| arcsecond in Δψ and a tenth arcsecond in Δε will suffice, "then we
#| may drop" the squared and cubed terms from sub node-longitude (given above).
#| This sub does just that, and calls hlinear (not hcubic, of course) on the
#| result.
sub node-longitude-linear( $jc --> Math::Angle ) {
        Math::Angle.new( :deg( hlinear( $jc, 125.04452, -1934.136261) ) )
}

#| L : mean longitude of the Sun (p 144 bot); similar to the linear
#| terms of Astro::Sun::longitude-mean, which is quintic, shown in
#| comment above.
sub sun-longitude-mean( $jc --> Math::Angle ) {
        Math::Angle.new( :deg( hlinear( $jc, 280.4665,    36000.7698 ) ) )
}

#| L′ : mean longitude of the Moon (p 144 bot); similar to the linear
#| terms of Astro::Moon::moon-longitude-mean, which is quartic, shown
#| in comment above.
sub moon-longitude-mean( $jc --> Math::Angle ) {
        Math::Angle.new( :deg( hlinear( $jc, 218.3165,    481267.8813 ) ) )
}

#| Δψ
sub nutation-in-longitude-linear( $jc --> Math::Angle ) is export {
        do with node-longitude-linear($jc) -> $omega {
                Math::Angle.new( :sec(
                          -17.20 * $omega.sin
                        -   1.32 * (2 * sun-longitude-mean($jc)).sin
                        -   0.23 * (2 * moon-longitude-mean($jc)).sin
                        +   0.21 * (2 * $omega).sin
                ) )
        }
}

#| Δε
sub nutation-in-obliquity-linear( $jc --> Math::Angle ) is export {
        do with node-longitude-linear($jc) -> $omega {
                Math::Angle.new( :sec(
                            9.20 * $omega.cos
                        +   0.57 * (2 * sun-longitude-mean($jc)).cos
                        +   0.10 * (2 * moon-longitude-mean($jc)).cos
                        +   0.09 * (2 * $omega).cos
                ) )
        }
}

# When full accuracy is not needed (nearest arcsecond suffices), use
#       nutation-in-longitude-linear($jc)               for Δψ  and
#       nutation-in-obliquity-linear($jc)               for Δε

# vi: expandtab shiftwidth=8
