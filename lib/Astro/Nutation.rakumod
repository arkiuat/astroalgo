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
           the trig function: these are in the tables @COS-COEFFS-NUT
           and @SIN-COEFFS-NUT.
        2. five subcoefficients for a linear expression in five basic
           astronomical functions of T, which linear expression
           serves as the ARGUMENT of the trig function: these are in
           the table @INNER-COEFFS.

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

In this implementation we construct the coefficient of the trigfxn as
  hlinear( $jc, |@$_ )
where @$_ is a single row of the table, and we construct the argument of the
trigfxn as
  @$_ Z* ($D, $M, $Mp, $F, $O)

=end comment

#######
# The five astronomical functions entering into argument of the 212 terms
#
#    moon-from-sun-mean, the mean elongation (between Sun and Moon)
#    earth-from-perihelion-mean, Sun's mean anomaly
#    moon-from-perigee-mean, Moon's mean anomaly
#    moon-from-node-mean, Moon's argument of latitude
#    node-longitude, longitude of Moon's northward node
#
# Many of these are (usually lower-precision) near-duplicates of similar
# functions defined in Astro::Moon, the content of which in
# shown in the comment for each.


#| D : mean elongation (p 144, Moon-Sun angle); similar to cubic terms of
#| Astro::Moon::moon-from-sun-mean, which is quartic, shown here:
# norm-deg(hquartic(
#               $jc, 297.8501921, 445267.1114034, -0.0018819, 1/545868,
# -1/113065000))
sub moon-from-sun-mean( Real $jc --> Math::Angle ) is export(:test) {
        norm-deg( hcubic(
                $jc, 297.85036,   445267.111480,  -0.0019142, 1/189474
        ) )
}

#| M : Sun's mean anomaly (p 144, Earth-perihelion angle)
#| similar to Astro::Moon::earth-from-perihelion-mean, shown here:
# norm-deg(hcubic(
#               $jc, 357.5291092, 35999.0502909, -0.0001536, 1/24490000) )
sub earth-from-perihelion-mean( Real $jc --> Math::Angle ) is export(:test) {
        norm-deg( hcubic(
                $jc, 357.52772,   35999.050340,  -0.0001603, 1/300000
        ) )
}

#| M′ : Moon's mean anomaly (p 144, Moon-perigee angle)
#| similar to cubic terms of the quartic Astro::Moon::moon-from-perigee-mean,
#| shown here:
# norm-deg(hquartic(
#               $jc, 134.9633694, 477198.8675055, 0.0087414, 1/69699,
# -1/14712000))
sub moon-from-perigee-mean( Real $jc --> Math::Angle ) is export(:test) {
        norm-deg( hcubic(
                $jc, 134.96298,   477198.867398,  0.0086972, 1/56250
        ) )
}

#| F : argument of latitude (p 144, Moon-node angle)
#| similar to cubic terms of the quartic Astro::Moon::moon-from-node-mean,
#| shown here:
# norm-deg(hquartic(
#               $jc, 93.2720950, 483202.0175233, -0.0036539, -1/3256000,
# 1/863310000))
sub moon-from-node-mean( Real $jc --> Math::Angle ) is export(:test) {
        norm-deg( hcubic(
                $jc, 93.27191,   483202.017538,  -0.0036825,  1/327270
        ) )
}

#| Ω : longitude of Moon's ascending node per mean equinox, p 144
#| should this be renamed node-longitude-mean?
sub node-longitude( Real $jc --> Math::Angle ) is export(:test) {
        norm-deg( hcubic(
                $jc, 125.04452,   -1934.136261, 0.0020708, 1/450000
        ) )
}


=begin comment
The following tables are taken from
 https://astrogreg.com/snippets/nutation1980/nutation1980.html
Here the coefficients are presented in the same order as in the
"Explanatory Supplement to the Astronomical Almanac 1992", which
is the same order used in NASA's SPICE library, and IAU's SOFA.

To compute with these, they should be sorted from least significant to
most significant, then accumulated in that order to prevent floating
point rounding.

NOTE that pymeeus (like Meeus) splits these into three different tables,
one of coefficients for the arguments, a second of coefficients of the sines,
and a third for coefficients of the cosines. I've followed that model.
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

my constant @FULL-NUTATION-COEFFS =
#   inner coefficients                outer coefficients
#    D   M   Mp  F   Ω
[           Nil,                    &sin,               &cos     ],
[ [  0,  0,  0,  0,  1 ], [ -171996.0, -174.2], [ 92025.0,  8.9] ],
[ [  0,  0,  2, -2,  2 ], [  -13187.0,   -1.6], [  5736.0, -3.1] ],
[ [  0,  0,  2,  0,  2 ], [   -2274.0,   -0.2], [   977.0, -0.5] ],
[ [  0,  0,  0,  0,  2 ], [    2062.0,    0.2], [  -895.0,  0.5] ],
[ [  0,  1,  0,  0,  0 ], [    1426.0,   -3.4], [    54.0, -0.1] ],
[ [  1,  0,  0,  0,  0 ], [     712.0,    0.1], [    -7.0,  0.0] ],
[ [  0,  1,  2, -2,  2 ], [    -517.0,    1.2], [   224.0, -0.6] ],
[ [  0,  0,  2,  0,  1 ], [    -386.0,   -0.4], [   200.0,  0.0] ],
[ [  1,  0,  2,  0,  2 ], [    -301.0,    0.0], [   129.0, -0.1] ],
[ [  0, -1,  2, -2,  2 ], [     217.0,   -0.5], [   -95.0,  0.3] ],
[ [  1,  0,  0, -2,  0 ], [    -158.0,    0.0], [    -1.0,  0.0] ],
[ [  0,  0,  2, -2,  1 ], [     129.0,    0.1], [   -70.0,  0.0] ],
[ [ -1,  0,  2,  0,  2 ], [     123.0,    0.0], [   -53.0,  0.0] ],
[ [  0,  0,  0,  2,  0 ], [      63.0,    0.0], [    -2.0,  0.0] ],
[ [  1,  0,  0,  0,  1 ], [      63.0,    0.1], [   -33.0,  0.0] ],
[ [ -1,  0,  2,  2,  2 ], [     -59.0,    0.0], [    26.0,  0.0] ],
[ [ -1,  0,  0,  0,  1 ], [     -58.0,   -0.1], [    32.0,  0.0] ],
[ [  1,  0,  2,  0,  1 ], [     -51.0,    0.0], [    27.0,  0.0] ],
[ [  2,  0,  0, -2,  0 ], [      48.0,    0.0], [     1.0,  0.0] ],
[ [ -2,  0,  2,  0,  1 ], [      46.0,    0.0], [   -24.0,  0.0] ],
[ [  0,  0,  2,  2,  2 ], [     -38.0,    0.0], [    16.0,  0.0] ],
[ [  2,  0,  2,  0,  2 ], [     -31.0,    0.0], [    13.0,  0.0] ],
[ [  2,  0,  0,  0,  0 ], [      29.0,    0.0], [    -1.0,  0.0] ],
[ [  1,  0,  2, -2,  2 ], [      29.0,    0.0], [   -12.0,  0.0] ],
[ [  0,  0,  2,  0,  0 ], [      26.0,    0.0], [    -1.0,  0.0] ],
[ [  0,  0,  2, -2,  0 ], [     -22.0,    0.0], [     0.0,  0.0] ],
[ [ -1,  0,  2,  0,  1 ], [      21.0,    0.0], [   -10.0,  0.0] ],
[ [  0,  2,  0,  0,  0 ], [      17.0,   -0.1], [     0.0,  0.0] ],
[ [  0,  2,  2, -2,  2 ], [     -16.0,    0.1], [     7.0,  0.0] ],
[ [ -1,  0,  0,  2,  1 ], [      16.0,    0.0], [    -8.0,  0.0] ],
[ [  0,  1,  0,  0,  1 ], [     -15.0,    0.0], [     9.0,  0.0] ],
[ [  1,  0,  0, -2,  1 ], [     -13.0,    0.0], [     7.0,  0.0] ],
[ [  0, -1,  0,  0,  1 ], [     -12.0,    0.0], [     6.0,  0.0] ],
[ [  2,  0, -2,  0,  0 ], [      11.0,    0.0], [     0.0,  0.0] ],
[ [ -1,  0,  2,  2,  1 ], [     -10.0,    0.0], [     5.0,  0.0] ],
[ [  1,  0,  2,  2,  2 ], [      -8.0,    0.0], [     3.0,  0.0] ],
[ [  1,  1,  0, -2,  0 ], [      -7.0,    0.0], [     0.0,  0.0] ],
[ [  0,  1,  2,  0,  2 ], [       7.0,    0.0], [    -3.0,  0.0] ],
[ [  0, -1,  2,  0,  2 ], [      -7.0,    0.0], [     3.0,  0.0] ],
[ [  0,  0,  2,  2,  1 ], [      -7.0,    0.0], [     3.0,  0.0] ],
[ [ -2,  0,  0,  2,  1 ], [      -6.0,    0.0], [     3.0,  0.0] ],
[ [  1,  0,  0,  2,  0 ], [       6.0,    0.0], [     0.0,  0.0] ],
[ [  2,  0,  2, -2,  2 ], [       6.0,    0.0], [    -3.0,  0.0] ],
[ [  0,  0,  0,  2,  1 ], [      -6.0,    0.0], [     3.0,  0.0] ],
[ [  1,  0,  2, -2,  1 ], [       6.0,    0.0], [    -3.0,  0.0] ],
[ [  0, -1,  2, -2,  1 ], [      -5.0,    0.0], [     3.0,  0.0] ],
[ [  0,  0,  0, -2,  1 ], [      -5.0,    0.0], [     3.0,  0.0] ],
[ [  1, -1,  0,  0,  0 ], [       5.0,    0.0], [     0.0,  0.0] ],
[ [  2,  0,  2,  0,  1 ], [      -5.0,    0.0], [     3.0,  0.0] ],
[ [  2,  0,  0, -2,  1 ], [       4.0,    0.0], [    -2.0,  0.0] ],
[ [  0,  1,  2, -2,  1 ], [       4.0,    0.0], [    -2.0,  0.0] ],
[ [  1,  0,  0, -1,  0 ], [      -4.0,    0.0], [     0.0,  0.0] ],
[ [  0,  1,  0, -2,  0 ], [      -4.0,    0.0], [     0.0,  0.0] ],
[ [  1,  0, -2,  0,  0 ], [       4.0,    0.0], [     0.0,  0.0] ],
[ [  0,  0,  0,  1,  0 ], [      -4.0,    0.0], [     0.0,  0.0] ],
[ [ -2,  0,  2,  0,  2 ], [      -3.0,    0.0], [     1.0,  0.0] ],
[ [  1, -1,  0, -1,  0 ], [      -3.0,    0.0], [     0.0,  0.0] ],
[ [  1,  1,  0,  0,  0 ], [      -3.0,    0.0], [     0.0,  0.0] ],
[ [  1,  0,  2,  0,  0 ], [       3.0,    0.0], [     0.0,  0.0] ],
[ [  1, -1,  2,  0,  2 ], [      -3.0,    0.0], [     1.0,  0.0] ],
[ [ -1, -1,  2,  2,  2 ], [      -3.0,    0.0], [     1.0,  0.0] ],
[ [  3,  0,  2,  0,  2 ], [      -3.0,    0.0], [     1.0,  0.0] ],
[ [  0, -1,  2,  2,  2 ], [      -3.0,    0.0], [     1.0,  0.0] ],
[ [  0, -2,  2, -2,  1 ], [      -2.0,    0.0], [     1.0,  0.0] ],
[ [ -2,  0,  0,  0,  1 ], [      -2.0,    0.0], [     1.0,  0.0] ],
[ [  1,  1,  2,  0,  2 ], [       2.0,    0.0], [    -1.0,  0.0] ],
[ [ -1,  0,  2, -2,  1 ], [      -2.0,    0.0], [     1.0,  0.0] ],
[ [  2,  0,  0,  0,  1 ], [       2.0,    0.0], [    -1.0,  0.0] ],
[ [  1,  0,  0,  0,  2 ], [      -2.0,    0.0], [     1.0,  0.0] ],
[ [  3,  0,  0,  0,  0 ], [       2.0,    0.0], [     0.0,  0.0] ],
[ [  0,  0,  2,  1,  2 ], [       2.0,    0.0], [    -1.0,  0.0] ],
[ [ -1,  0,  2,  4,  2 ], [      -2.0,    0.0], [     1.0,  0.0] ],
[ [  2,  0, -2,  0,  1 ], [       1.0,    0.0], [     0.0,  0.0] ],
[ [  2,  1,  0, -2,  0 ], [       1.0,    0.0], [     0.0,  0.0] ],
[ [  0,  0, -2,  2,  1 ], [       1.0,    0.0], [     0.0,  0.0] ],
[ [  0,  1, -2,  2,  0 ], [      -1.0,    0.0], [     0.0,  0.0] ],
[ [  0,  1,  0,  0,  2 ], [       1.0,    0.0], [     0.0,  0.0] ],
[ [ -1,  0,  0,  1,  1 ], [       1.0,    0.0], [     0.0,  0.0] ],
[ [  0,  1,  2, -2,  0 ], [      -1.0,    0.0], [     0.0,  0.0] ],
[ [ -1,  0,  0,  0,  2 ], [       1.0,    0.0], [    -1.0,  0.0] ],
[ [  1,  0,  0, -4,  0 ], [      -1.0,    0.0], [     0.0,  0.0] ],
[ [ -2,  0,  2,  2,  2 ], [       1.0,    0.0], [    -1.0,  0.0] ],
[ [  2,  0,  0, -4,  0 ], [      -1.0,    0.0], [     0.0,  0.0] ],
[ [  1,  1,  2, -2,  2 ], [       1.0,    0.0], [    -1.0,  0.0] ],
[ [  1,  0,  2,  2,  1 ], [      -1.0,    0.0], [     1.0,  0.0] ],
[ [ -2,  0,  2,  4,  2 ], [      -1.0,    0.0], [     1.0,  0.0] ],
[ [ -1,  0,  4,  0,  2 ], [       1.0,    0.0], [     0.0,  0.0] ],
[ [  1, -1,  0, -2,  0 ], [       1.0,    0.0], [     0.0,  0.0] ],
[ [  2,  0,  2, -2,  1 ], [       1.0,    0.0], [    -1.0,  0.0] ],
[ [  2,  0,  2,  2,  2 ], [      -1.0,    0.0], [     0.0,  0.0] ],
[ [  1,  0,  0,  2,  1 ], [      -1.0,    0.0], [     0.0,  0.0] ],
[ [  0,  0,  4, -2,  2 ], [       1.0,    0.0], [     0.0,  0.0] ],
[ [  3,  0,  2, -2,  2 ], [       1.0,    0.0], [     0.0,  0.0] ],
[ [  1,  0,  2, -2,  0 ], [      -1.0,    0.0], [     0.0,  0.0] ],
[ [  0,  1,  2,  0,  1 ], [       1.0,    0.0], [     0.0,  0.0] ],
[ [ -1, -1,  0,  2,  1 ], [       1.0,    0.0], [     0.0,  0.0] ],
[ [  0,  0, -2,  0,  1 ], [      -1.0,    0.0], [     0.0,  0.0] ],
[ [  0,  0,  2, -1,  2 ], [      -1.0,    0.0], [     0.0,  0.0] ],
[ [  0,  1,  0,  2,  0 ], [      -1.0,    0.0], [     0.0,  0.0] ],
[ [  1,  0, -2, -2,  0 ], [      -1.0,    0.0], [     0.0,  0.0] ],
[ [  0, -1,  2,  0,  1 ], [      -1.0,    0.0], [     0.0,  0.0] ],
[ [  1,  1,  0, -2,  1 ], [      -1.0,    0.0], [     0.0,  0.0] ],
[ [  1,  0, -2,  2,  0 ], [      -1.0,    0.0], [     0.0,  0.0] ],
[ [  2,  0,  0,  2,  0 ], [       1.0,    0.0], [     0.0,  0.0] ],
[ [  0,  0,  2,  4,  2 ], [      -1.0,    0.0], [     0.0,  0.0] ],
[ [  0,  1,  0,  1,  0 ], [       1.0,    0.0], [     0.0,  0.0] ];

my constant @NUTATION-COEFFS = [
        [ Nil, &sin, &cos ],
        |@FULL-NUTATION-COEFFS[1..*].grep({$_[1;1].abs >= 3})
];

=begin comment
my constant @NUTATION-COEFFS =
#   inner coefficients                outer coefficients
#    D   M   Mp  F   Ω
[           Nil,                    &sin,               &cos     ],
[ [  0,  0,  0,  0,  1 ], [ -171996.0, -174.2], [ 92025.0,  8.9] ],
[ [  0,  0,  2, -2,  2 ], [  -13187.0,   -1.6], [  5736.0, -3.1] ],
[ [  0,  0,  2,  0,  2 ], [   -2274.0,   -0.2], [   977.0, -0.5] ],
[ [  0,  0,  0,  0,  2 ], [    2062.0,    0.2], [  -895.0,  0.5] ],
[ [  0,  1,  0,  0,  0 ], [    1426.0,   -3.4], [    54.0, -0.1] ],
[ [  1,  0,  0,  0,  0 ], [     712.0,    0.1], [    -7.0,  0.0] ],
[ [  0,  1,  2, -2,  2 ], [    -517.0,    1.2], [   224.0, -0.6] ],
[ [  0,  0,  2,  0,  1 ], [    -386.0,   -0.4], [   200.0,  0.0] ],
[ [  1,  0,  2,  0,  2 ], [    -301.0,    0.0], [   129.0, -0.1] ],
[ [  0, -1,  2, -2,  2 ], [     217.0,   -0.5], [   -95.0,  0.3] ],
[ [  1,  0,  0, -2,  0 ], [    -158.0,    0.0], [    -1.0,  0.0] ],
[ [  0,  0,  2, -2,  1 ], [     129.0,    0.1], [   -70.0,  0.0] ],
[ [ -1,  0,  2,  0,  2 ], [     123.0,    0.0], [   -53.0,  0.0] ],
[ [  0,  0,  0,  2,  0 ], [      63.0,    0.0], [    -2.0,  0.0] ],
[ [  1,  0,  0,  0,  1 ], [      63.0,    0.1], [   -33.0,  0.0] ],
[ [ -1,  0,  2,  2,  2 ], [     -59.0,    0.0], [    26.0,  0.0] ],
[ [ -1,  0,  0,  0,  1 ], [     -58.0,   -0.1], [    32.0,  0.0] ],
[ [  1,  0,  2,  0,  1 ], [     -51.0,    0.0], [    27.0,  0.0] ],
[ [  2,  0,  0, -2,  0 ], [      48.0,    0.0], [     1.0,  0.0] ],
[ [ -2,  0,  2,  0,  1 ], [      46.0,    0.0], [   -24.0,  0.0] ],
[ [  0,  0,  2,  2,  2 ], [     -38.0,    0.0], [    16.0,  0.0] ],
[ [  2,  0,  2,  0,  2 ], [     -31.0,    0.0], [    13.0,  0.0] ],
[ [  2,  0,  0,  0,  0 ], [      29.0,    0.0], [    -1.0,  0.0] ],
[ [  1,  0,  2, -2,  2 ], [      29.0,    0.0], [   -12.0,  0.0] ],
[ [  0,  0,  2,  0,  0 ], [      26.0,    0.0], [    -1.0,  0.0] ],
[ [  0,  0,  2, -2,  0 ], [     -22.0,    0.0], [     0.0,  0.0] ],
[ [ -1,  0,  2,  0,  1 ], [      21.0,    0.0], [   -10.0,  0.0] ],
[ [  0,  2,  0,  0,  0 ], [      17.0,   -0.1], [     0.0,  0.0] ],
[ [  0,  2,  2, -2,  2 ], [     -16.0,    0.1], [     7.0,  0.0] ],
[ [ -1,  0,  0,  2,  1 ], [      16.0,    0.0], [    -8.0,  0.0] ],
[ [  0,  1,  0,  0,  1 ], [     -15.0,    0.0], [     9.0,  0.0] ],
[ [  1,  0,  0, -2,  1 ], [     -13.0,    0.0], [     7.0,  0.0] ],
[ [  0, -1,  0,  0,  1 ], [     -12.0,    0.0], [     6.0,  0.0] ],
[ [  2,  0, -2,  0,  0 ], [      11.0,    0.0], [     0.0,  0.0] ],
[ [ -1,  0,  2,  2,  1 ], [     -10.0,    0.0], [     5.0,  0.0] ],
[ [  1,  0,  2,  2,  2 ], [      -8.0,    0.0], [     3.0,  0.0] ],
[ [  1,  1,  0, -2,  0 ], [      -7.0,    0.0], [     0.0,  0.0] ],
[ [  0,  1,  2,  0,  2 ], [       7.0,    0.0], [    -3.0,  0.0] ],
[ [  0, -1,  2,  0,  2 ], [      -7.0,    0.0], [     3.0,  0.0] ],
[ [  0,  0,  2,  2,  1 ], [      -7.0,    0.0], [     3.0,  0.0] ],
[ [ -2,  0,  0,  2,  1 ], [      -6.0,    0.0], [     3.0,  0.0] ],
[ [  1,  0,  0,  2,  0 ], [       6.0,    0.0], [     0.0,  0.0] ],
[ [  2,  0,  2, -2,  2 ], [       6.0,    0.0], [    -3.0,  0.0] ],
[ [  0,  0,  0,  2,  1 ], [      -6.0,    0.0], [     3.0,  0.0] ],
[ [  1,  0,  2, -2,  1 ], [       6.0,    0.0], [    -3.0,  0.0] ],
[ [  0, -1,  2, -2,  1 ], [      -5.0,    0.0], [     3.0,  0.0] ],
[ [  0,  0,  0, -2,  1 ], [      -5.0,    0.0], [     3.0,  0.0] ],
[ [  1, -1,  0,  0,  0 ], [       5.0,    0.0], [     0.0,  0.0] ],
[ [  2,  0,  2,  0,  1 ], [      -5.0,    0.0], [     3.0,  0.0] ],
[ [  2,  0,  0, -2,  1 ], [       4.0,    0.0], [    -2.0,  0.0] ],
[ [  0,  1,  2, -2,  1 ], [       4.0,    0.0], [    -2.0,  0.0] ],
[ [  1,  0,  0, -1,  0 ], [      -4.0,    0.0], [     0.0,  0.0] ],
[ [  0,  1,  0, -2,  0 ], [      -4.0,    0.0], [     0.0,  0.0] ],
[ [  1,  0, -2,  0,  0 ], [       4.0,    0.0], [     0.0,  0.0] ],
[ [  0,  0,  0,  1,  0 ], [      -4.0,    0.0], [     0.0,  0.0] ],
[ [ -2,  0,  2,  0,  2 ], [      -3.0,    0.0], [     1.0,  0.0] ],
[ [  1, -1,  0, -1,  0 ], [      -3.0,    0.0], [     0.0,  0.0] ],
[ [  1,  1,  0,  0,  0 ], [      -3.0,    0.0], [     0.0,  0.0] ],
[ [  1,  0,  2,  0,  0 ], [       3.0,    0.0], [     0.0,  0.0] ],
[ [  1, -1,  2,  0,  2 ], [      -3.0,    0.0], [     1.0,  0.0] ],
[ [ -1, -1,  2,  2,  2 ], [      -3.0,    0.0], [     1.0,  0.0] ],
[ [  3,  0,  2,  0,  2 ], [      -3.0,    0.0], [     1.0,  0.0] ],
[ [  0, -1,  2,  2,  2 ], [      -3.0,    0.0], [     1.0,  0.0] ];
=end comment

=begin comment
#    for coeffs in the argument to sin/cos
my constant @INNER-COEFFS = [
#          D    M    Mp   F    Ω      <-- the subterm of each coefficient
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
=end comment

=begin comment
As explained above, each term (sine or cosine) in the sum that makes up
the correction for each of the two components of nutation is a linear
polynomial in T, with two coefficients, the constant term and the
multiplier of T. The array @OUTER-COEFFS has two elements which are subarrays;
the first element of the first subarray is the sin function, and the
the first element of the second subarray is the cos function. The remaining
elements are the paired terms of the linear polynomial in T that makes
up the coefficient of the sin or cos function in a term of the sum.
=end comment

=begin comment
#   coefficients of sin and cos
#    constant-term  coeff-of-T
my constant @OUTER-COEFFS =
[
    [
        &sin,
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
    ],
    [
        &cos,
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
        [      0,  0   ]
    ]
];
=end comment

#| all expected as Reals in degrees of angle, not Math::Angle objects
sub nutation-factors( Real $jc --> List ) is export(:test) {
        moon-from-sun-mean( $jc ).deg,            # D,  elongation
        earth-from-perihelion-mean( $jc ).deg,    # M,  Sun's anomaly
        moon-from-perigee-mean( $jc ).deg,        # Mp, Moon's anomaly
        moon-from-node-mean( $jc ).deg,           # F,  arg of latitude
        node-longitude( $jc ).deg                 # O,  longitude of node
}

#| generic nutation function: @NUTATION-COEFFS is structured so that
#| the first row contains three elements, Nil, &sin, &cos
#|      @NUTATION-COEFFS[0] = [Nil, &sin, &cos];
#| and all the remaining rows contain three arrays each, the
#| first being the inner coefficients (multipliers of the five
#| angles), the second being the outer coefficients of the sine
#| terms, and the third being the outer coefficients of the
#| cosine terms.
#|
#| So for @inner we want @NUTATION-COEFFS[1..*].map({ $_[0] })
#| and for @outer we want @NUTATION-COEFFS[1..*].map({ $_[$index] })
#|
#| @NUTATION_COEFFS is pre-grepped to match Meeus's terms, but
#| if we want to just have a single table instead of duplicating
#| so much data, the relevant .grep call to insert at the front
#| of the .map chain is
#|
#|      .grep({$_[1;1].abs >= 3})
#|
#sub nutation( Real $jc, @outer-coeffs, @angles = nutation-factors($jc)
sub nutation( Real $jc, Int $index, @angles = nutation-factors($jc)
--> Math::Angle ) {
        my @inner = @NUTATION-COEFFS[1..*].map({ $_[0] }).map({
                [+] ( @$_ Z* @angles )
        });
        my &trigfxn = @NUTATION-COEFFS[0;$index];
        my @outer = @NUTATION-COEFFS[1..*].map({ $_[$index] }).map({
                hlinear( $jc, |@$_ )
        });
#       my @inner = @INNER-COEFFS.map({
#               [+] ( @$_ Z* @angles )
#       });
#       my &trigfxn = @outer-coeffs[0];
#       my @outer = @outer-coeffs[1..*].map({
#               hlinear( $jc, |@$_ )
#       });
        my $sum = 0;
        for ( (@outer Z @inner).sort({$^a[0].abs <=> $^b[0].abs}) ) {
                next unless $_[0];
                $sum += ( $_[0] * &trigfxn( $_[1]) )
        }
        norm-sec( $sum / 10000 )
}

#  Δψ & Δε : the parameter @angles is provided so that we don't have to
#  compute all the nutation factors twice here
sub nutation-components( Real $jc, @angles = nutation-factors($jc)
--> List ) is export {
        nutation( $jc, 1, @angles ),     #  Δψ
        nutation( $jc, 2, @angles )      #  Δε
}

#  Δψ
sub nutation-in-longitude( Real $jc, @angles = nutation-factors($jc)
--> Math::Angle ) is export {
        nutation( $jc, 1, @angles )
}

#  Δε
sub nutation-in-obliquity( Real $jc, @angles = nutation-factors($jc)
--> Math::Angle ) is export {
        nutation( $jc, 2, @angles )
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
