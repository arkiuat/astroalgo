unit module Astro::Nutation:ver<0.1.0>:auth<codeberg:arkiuat>:api<0>;
use Math::Angle;
use Math::Horner;

=begin comment
Ch 22,  Nutation and Earth's Obliquity (Meeus 1998)

Nutation is the wobbling or nodding of the Earth's axis of rotation.
It is the tertiary component of Earth's rotation when we break that out
into three components:
        1. primary rotation, the day-night cycle (and sidereal parallel)
        2. precession, around the axis of the ecliptic (~26 kiloyears)
        3. nutation, with a main cycle of ~18.6 years (like Moon's nodes)

Nutation affects both
        1. the (ecliptical) longitude coordinate of all objects, and
        2. Earth's obliquity (the angle of the equator to the ecliptic)

This module contains functions for computing
        Δψ      nutation in longitude
        Δε      nutation in obliquity
        ε0      Earth's mean obliquity (to which Δε is applied)

First we give the most accurate available functions for these, but
at the end of the module less-accurate versions are given which may
run faster and/or use less memory. Use the less-accurate versions
when running into resource constraints and/or if the precision
requirements are loose enough.

Time is in ET Julian-centuries from epoch J2000.0 throughout, namely
(JDE - 2451545)/36525, JDE being Julian days in ET (UT1 + ΔT). When
a formula calls for Julian-millennia (or even myriennia), we use Julian
centuries as the argument and make the adjustment (/=10 or /=100)
internally to the function implementing the formula.

To compute Δψ and Δε, we implement the 1980 IAU theory of nutation,
which gives coefficients in units of 100 mas (microarcseconds,
i.e. 0.0001″, approximately half a nanoradian or 80 picoturns),
and so presumably yields a similar degree of accuracy. This theory
gives Δψ (nutation in longitude) as a sum of 106 sines and Δε
(nutation in obliquity) as a sum of 106 cosines.

Each of these 212 trig-function terms comprises

        1. two subcoefficients for a linear polynomial in T (Julian
           centuries), which polynomial serves as the COEFFICIENT of
           the trig function, and
        2. five subcoefficients for a linear expression in five basic
           astronomical functions of T, which linear expression
           serves as the ARGUMENT of the trig function.

Of these 106 sets of subcoefficients, Meeus omits all but the 63 most
significant sine terms and all but the 38 most significant cosine
terms by ignoring the terms with coefficient smaller than 300
mas (1.5 nrad, 200 pturn). Consider omitting these also.

The ARGUMENT of each trig-function is a linear combination of D, M,
Mp, F, & Ω (respectively: mean elongation, Sun's anomaly, Moon's anomaly,
argument of latitude, & longitude of Moon's northward node). We obtain
these five quantities from the five functions immediately following this
long comment, and construct the linear combination using the table with
five-element rows (the subcoefficents in the ARGUMENT).

The COEFFICIENT of each trigfxn is a linear polynomial (literally,
as in not quadratic, cubic, etc) in T (Julian centuries of ET from epoch
J2000.0). Each coefficient-of-the-trigfx is constructed from T using the
second element as the multiplier of T and the first element as a constant
term added to that result. The sines (making up Δψ) and the cosines (making
up Δε) each have their own table for this purpose.

In this implementation we construct the coefficient of
the trigfxn as:
  hlinear( $jc, |@$_ )
where @$_ is a single row of the table.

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

=begin comment
First calculate the array of all the arguments of the trigfxns:

my @arg   = @ARG_COEFFS_NUT.map({ @$_ Z* ($D, $M, $Mp, $F, $O) })

Then calculate the array of all the coefficients of the trigfxns:

my @coeff = @SIN_COEFFS_NUT.map({ hlinear( $jc, |@$_ ) });

see nutation-in-longitude below for start
=end comment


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
        my @arg   = @ARG_COEFFS_NUT.map({ @$_ Z* ($D, $M, $Mp, $F, $O) });
        my @coeff = @SIN_COEFFS_NUT.map({ hlinear( $jc, |@$_ ) });
        for @coeff Z @arg {
                next unless [+] @$_[0];
                $sinsum +=   @$_[0] * sin( @$_[1] )
        }
        Math::Angle.new(:sec($sinsum / 10000))
}

########
#   Earth's obliquity is the angle made by the equator to the ecliptic.
#   First we obtain the angle of the mean equator, ε0, which ignores
#   nutation. From this we can can obtain ε, the angle of the true equator

#| The "starting value" for ε0, formula 22.2 and 22.3 (p 147)
#| It serves as the constant term among the coefficients in the polynomial,
#| and works out to 84381.448 when converted to units compatible with the
#| other coefficients, which are all given in arcseconds.
constant MEAN-OBLIQUITY-BASIS := Math::Angle.new(
        :23deg :26min :sec(21.448)
).deg * 60 * 60;

#| Lasker's formula for ε0 (22.3, p 147) is a polynomial of degree 10
#| and is accurate to within 1/100 arcsecond in its domain of of no more
#| than 100 centuries before or after the epoch.
sub earth-obliquity-mean( $jc, :$force = False
--> Math::Angle ) is export {
        if $jc.abs > 100 {           #= error > 2 arcsec
                fail 'mean obliquity will be meaningless' unless $force;
                warn 'mean obliquity error > 2 arcseconds'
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

#| angle of equator to ecliptic, corrected for nutation, p 147
sub earth-obliquity-true( $jc --> Math::Angle ) is export {
        earth-obliquity-mean($jc) + nutation-in-obliquity($jc)
}


#### The additional versions of the above functions given below
#### are less accurate but may be faster and/or use less memory.
#### Use these if running into resource constraints.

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
        Math::Angle.new( :deg( hlinear( $jc, 125.04452,  -1934.136261 ) ) )
}

#| L : mean longitude of the Sun (p 144 bot); similar to the linear terms
#|  of the quintic Astro::Sun::longitude-mean, shown in comment above.
sub sun-longitude-mean( $jc --> Math::Angle ) {
        Math::Angle.new( :deg( hlinear( $jc, 280.4665,   36000.7698    ) ) )
}

#| L′ : mean longitude of the Moon (p 144 bot); similar to the linear terms
#|  of the quartic Astro::Moon::longitude-mean, shown in comment above.
sub moon-longitude-mean( $jc --> Math::Angle ) {
        Math::Angle.new( :deg( hlinear( $jc, 218.3165,  481267.8813    ) ) )
}

#| approximate Δψ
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

#| approximate Δε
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
# 


#| The IAU's fomula for ε0 (22.2, p 147):
#| prefer Lasker's formula earth-obliquity-mean() unless resource-constrained.
sub earth-obliquity-mean-cubic( $jc, :$force = False
--> Math::Angle ) is export {
        if $jc.abs > 40 {
                fail 'use earth-obliquity-mean instead' unless $force;
                warn 'mean obliquity error > 10 arcseconds'
        }
        elsif $jc.abs > 20 {
                warn 'mean obliquity error > 1 arcsecond' unless $force;
        }
        Math::Angle.new( :sec( hcubic($jc,
                                      MEAN-OBLIQUITY-BASIS,
                                      -46.8150,
                                        0.00059,
                                        0.001813
        ) ) )
}

#| approximate angle of equator to ecliptic, corrected for nutation, p 147
sub earth-obliquity-true-cubic( $jc --> Math::Angle ) is export {
        earth-obliquity-mean-cubic($jc) + nutation-in-obliquity-linear($jc)
}

# vi: expandtab shiftwidth=8
