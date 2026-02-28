unit module Astro::Nutation:ver<0.1.0>:auth<codeberg:arkiuat>:api<0>;
use Math::Angle;
use Math::Horner;
# I just found a much better online presentation of the 1980
# theory that also presents the IAU's 2000 theory, which I had
# not known about before today:
# https://www.neoprogrammics.com/nutations/index.php
#
#
# After the initial General documentation section, there are three main
# sections to this module; search for one of the following section-titles
# to skip ahead:
#
#       0. General
#       1. Wrappers
#       2. Simple
#       3. High-precision

###################################
#
#       0. General
#
###################################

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
        ε       Earth's true obliquity (ε0 + Δε)

First we give the low-precision functions for these, but at the
end of the module we attempt an implementation of Meeus's version
of the 1980 IAU theory of nutation, which is currently buggy, and
when complete may either run more slowly or require more memory
or both.

Time is in ET Julian-centuries from epoch J2000.0 throughout, namely
(JDE - 2451545)/36525, JDE being Julian days in ET (UT1 + ΔT). When
a formula calls for Julian-millennia (or even myriennia), we use Julian
centuries as the argument and make the adjustment (/=10 or /=100)
internally to the function implementing the formula.

Currently the more accurate functions are not working, except
for nutation-in-longitude and earth-obliquity-mean (Lasker's
formula). For nutation in obliquity and for true obliquity,
currently use the function nutation-in-obliquity-linear,
which is supposed to be accurate to within a tenth of an
arcsecond.

As of Feb 2026, for the single test example I've been working with,
we have the following errors in the IAU 1980 theory of
nutation (the first two, and fourth), in Lasker's formula
(third), and infally in the *approximation* for nutation in
longitude, which we'll have to use anyway because it's doing
better than the my implementation of the IAU 1980 version.

nutation in longitude         21″     (s/b much less than 1″)
nutation in obliquity          7″     (s/b much less than 1″)
mean obliquity (Lasker's)      0.25″  (almost good enough)
true obliquity                 7″     (clearly not from Lasker's)
nutation in longitude, approx  0.21″  (almost good enough)

Since the total correction for each of the two nutation
components is less than 10″, these two errors are completely
unacceptable.  Fortunately, the *approximate* nutation in
longitude seems to be almost good enough, and the *approximate*
nutation in obliquity is passing the test.

Although earth-obliquity-mean-h10 (Lasker's formula) seems almost
good enough, earth-obliquity-mean-cubic performs *much* better for the
single example. Need more examples to test.
=end comment

###################################
#
#       1. Wrappers
#
###################################

=begin comment
Define the next three subs to call the currently most acceptable
versions, which as of 2026 February are the "low-precision" ones,
as my implementations of Lasker's formula and the AU 1980 theory
of notation are both still buggy.
=end comment

sub nutation-in-longitude( Real $jc --> Math::Angle ) is export {
        nutation-in-longitude-linear( $jc )
}
#sub nutation-in-longitude( Real $jc --> Math::Angle ) {
#       nutation-in-longitude-iau1980( $jc )
#}

sub nutation-in-obliquity( Real $jc --> Math::Angle ) is export {
        nutation-in-obliquity-linear( $jc )
}
#sub nutation-in-obliquity( Real $jc --> Math::Angle ) is export {
#       nutation-in-obliquity-iau1980( $jc )
#}

sub earth-obliquity-mean( Real $jc, :$force = False
--> Math::Angle ) is export {
        earth-obliquity-mean-cubic($jc, :$force)
}
#sub earth-obliquity-mean( $jc, :$force = False --> Math::Angle ) {
#       earth-obliquity-mean-h10( $jc, :$force )
#}

#| this last one never needs to be modified as it depends on two
#| immediately above that get modified instead
sub earth-obliquity-true( Real $jc,  :$force = False
--> Math::Angle ) is export {
        earth-obliquity-mean( $jc, :$force )
      + nutation-in-obliquity( $jc )
}


###################################
#
#       2. Simple
#
###################################

=begin comment
Meeus tells us that the functions in this section give the following
accuracy:
  nutation in longitude (Δψ): 0.5 arcminutes ( 2 microrad, 400 nanoturns)
  nutation in obliquity (Δε): 0.1 arcminutes ( 500 nanorad, 80 nanoturns)

To compute Δψ and Δε, the low-precision functions use approximations
of the longitude of Moon's northward node and of the Sun's and Moon's
longitude. These semi-duplicate functions that exist elsewhere, so we
document some of the resemblances below.

We should probably move sun-longitude-mean into Astro::Sun and distinguish
it as Astro::Sun::longitude-mean-linear. Astro::Sun::longitude-mean (the
quintic) is
        norm-deg( hquintic($jc, 280.4664567, 360007.6982779,
        0.03032028,1/49931,-1/15300,-1/2000000)))

We should also probably move & rename moon-longitude-mean to
Astro::Moon::longitude-mean-linear.
Astro::Moon::longitude-mean (the quartic) is
        norm-deg(hquartic( $jc, 218.3164477, 481267.88123421,
        -0.0015786, 1/538841, 1/65194000))

So far, the routines in Astro::Moon do not require the longitude
of the Moon's northward node, but get by with only the Moon's
argument of latitude (the angle between node and Moon), so there
is no outside parallel to the two node-longitude subroutines in
this module.

QUESTION: Do these first three not need to be normalized? Why aren't we
calling norm-deg on these horner polynomials here? XXX

=end comment

#| Ω    longitude of Moon's ascending node, measured from mean equinox of date
#|      (less precise version) p 144
#| "if an accuracy of half an arcsecond in Δψ and a tenth arcsecond in Δε
#| will suffice, then we may drop" the squared and cubed terms from the
#| node-longitude subroutine (given below in the IAU 1980 theory section).
#| That results in this subroutine.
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

#| The "starting value" for ε0, formula 22.2 and 22.3 (p 147)
#| It serves as the constant term among the coefficients in the polynomial,
#| and works out to 84381.448 when converted to units compatible with the
#| other coefficients, which are all given in arcseconds.
constant MEAN-OBLIQUITY-BASIS := Math::Angle.new(
        :23deg :26min :sec(21.448)
).deg * 60 * 60;

#| The IAU's formula for ε0 (22.2, p 147):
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
sub earth-obliquity-true-cubic( Real $jc --> Math::Angle ) is export {
        earth-obliquity-mean-cubic($jc) + nutation-in-obliquity-linear($jc)
}

###################################
#
#       3. High-precision
#
###################################

=begin comment
Implementation of the 1980 IAU theory of nutation

The 1980 IAU theory of nutation gives coefficients in units of 100
mas (microarcseconds, i.e.  0.0001″, approximately half a nanoradian
or 80 picoturns), and so presumably yields a similar degree of
accuracy. This theory gives Δψ (nutation in longitude) as a sum
of 106 sines and Δε (nutation in obliquity) as a sum of 106 cosines.

Each of these 212 trig-function terms comprises

        1. two subcoefficients for a linear polynomial in T (Julian
           centuries), which polynomial serves as the COEFFICIENT of
           the trig function: these are in the second and third subrows
           of @NUTATION-COEFFS
        2. five subcoefficients for a linear expression in five basic
           astronomical functions of T, which linear expression
           serves as the ARGUMENT of the trig function: these are in
           the first subrow of @NUTATION-COEFFS

Of these 106 sets of subcoefficients, Meeus omits all but the 63 most
significant sine terms and all but the 38 most significant cosine
terms by ignoring the terms with coefficient smaller than 300
mas (1.5 nrad, 200 pturn). We omit these from the computation also,
although they are listed here for those who want to use them.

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

The five astronomical functions entering into argument of the 212 terms

   moon-from-sun-mean:          $D, the mean elongation (between Sun and Moon)
   earth-from-perihelion-mean:  $M, Sun's mean anomaly
   moon-from-perigee-mean:      $Mp, Moon's mean anomaly
   moon-from-node-mean:         $F, Moon's argument of latitude
   node-longitude:              $O, longitude of Moon's northward node

Many of these are (usually lower-precision) near-duplicates of similar
functions defined in Astro::Moon, the content of which in
shown in the comment for each.

In this implementation we construct the coefficient of the trigfxn as
  hlinear( $jc, |@$_ )
and we construct the argument of the trigfxn as
  @$_ Z* ($D, $M, $Mp, $F, $O)
where @$_ is the appropriate subrow of @NUTATION-COEFFS.

=end comment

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

#| M′ : Moon's mean anomaly (p 144, Moon-perigee angle); similar to cubic
#| terms of the quartic Astro::Moon::moon-from-perigee-mean, shown here:
# norm-deg(hquartic(
#               $jc, 134.9633694, 477198.8675055, 0.0087414, 1/69699,
# -1/14712000))
sub moon-from-perigee-mean( Real $jc --> Math::Angle ) is export(:test) {
        norm-deg( hcubic(
                $jc, 134.96298,   477198.867398,  0.0086972, 1/56250
        ) )
}

#| F : argument of latitude (p 144, Moon-node angle); similar to cubic terms
#| of the quartic Astro::Moon::moon-from-node-mean, shown here:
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
The following table is taken from
 https://astrogreg.com/snippets/nutation1980/nutation1980.html
where it is labeled as Table 3.222.1, presumably of Explanatory
Supplement to the Astronomical Almanac 1992.
(Table 22.A, pp 144-5, Meeus 1998 is an abridgement of this.)

Astrogreg says: "To compute with these, they should be sorted from
least significant to most significant, then accumulated in that
order to prevent floating-point rounding." I believe this remark
about sorting indicates that we are to sort the resulting sines &
cosines by their absolute values, and add them (the actual terms,
not their absolute values) up in order from closest-to-zero to
furthest-from-zero. I'm not certain that the computation can be
entirely contained in Rat, nor that FatRat wouldn't make it
impossibly cumbersome, but one might experiment with those
possibilities later. If either of those works, however, either one
would obviate the concern about float rounding. In any case, we
follow Meeus's sort by the absolute value of the constant term in
the linear polynomial for the coefficient to the sine terms.

Astrogreg presents the coefficients in the same order as in the
Explanatory Supplement to the Astronomical Almanac 1992, which
is the same order used in NASA's SPICE library, and IAU's SOFA.
However, we present them in the same order that Meeus shows in
the 1998 book.

As explained above, the correction for each of the two components
of nutation is the sum of several terms (all sines for the nutation
in longitude, and all cosines for the nutation in obliquity). The
argument of each trig function is a linear combination of the five
angles; the inner coefficients for these are in the first subrow
of each row. The coefficient of each trig function is a linear
polynomial in T, with two coefficients, the constant term and the
multiplier of T. The second and third subrows of array @NUTATION-COEFFS
are are these outer coefficients respectively for the sine terms
and the cosine terms.
=end comment

my constant @FULL-NUTATION-COEFFS =
#   inner coefficients                outer coefficients
#    D   M   Mp  F   Ω
[           Nil,                   &sin,                &cos       ],
[ [  0,  0,  0,  0,  1 ], [ -171996,   -174.2 ], [ 92025,    8.9 ] ],
[ [  0,  0,  2, -2,  2 ], [  -13187,     -1.6 ], [  5736,   -3.1 ] ],
[ [  0,  0,  2,  0,  2 ], [   -2274,     -0.2 ], [   977,   -0.5 ] ],
[ [  0,  0,  0,  0,  2 ], [    2062,      0.2 ], [  -895,    0.5 ] ],
[ [  0,  1,  0,  0,  0 ], [    1426,     -3.4 ], [    54,   -0.1 ] ],
[ [  1,  0,  0,  0,  0 ], [     712,      0.1 ], [    -7,    0   ] ],
[ [  0,  1,  2, -2,  2 ], [    -517,      1.2 ], [   224,   -0.6 ] ],
[ [  0,  0,  2,  0,  1 ], [    -386,     -0.4 ], [   200,    0   ] ],
[ [  1,  0,  2,  0,  2 ], [    -301,      0   ], [   129,   -0.1 ] ],
[ [  0, -1,  2, -2,  2 ], [     217,     -0.5 ], [   -95,    0.3 ] ],
[ [  1,  0,  0, -2,  0 ], [    -158,      0   ], [    -1,    0   ] ],
[ [  0,  0,  2, -2,  1 ], [     129,      0.1 ], [   -70,    0   ] ],
[ [ -1,  0,  2,  0,  2 ], [     123,      0   ], [   -53,    0   ] ],
[ [  0,  0,  0,  2,  0 ], [      63,      0   ], [    -2,    0   ] ],
[ [  1,  0,  0,  0,  1 ], [      63,      0.1 ], [   -33,    0   ] ],
[ [ -1,  0,  2,  2,  2 ], [     -59,      0   ], [    26,    0   ] ],
[ [ -1,  0,  0,  0,  1 ], [     -58,     -0.1 ], [    32,    0   ] ],
[ [  1,  0,  2,  0,  1 ], [     -51,      0   ], [    27,    0   ] ],
[ [  2,  0,  0, -2,  0 ], [      48,      0   ], [     1,    0   ] ],
[ [ -2,  0,  2,  0,  1 ], [      46,      0   ], [   -24,    0   ] ],
[ [  0,  0,  2,  2,  2 ], [     -38,      0   ], [    16,    0   ] ],
[ [  2,  0,  2,  0,  2 ], [     -31,      0   ], [    13,    0   ] ],
[ [  2,  0,  0,  0,  0 ], [      29,      0   ], [    -1,    0   ] ],
[ [  1,  0,  2, -2,  2 ], [      29,      0   ], [   -12,    0   ] ],
[ [  0,  0,  2,  0,  0 ], [      26,      0   ], [    -1,    0   ] ],
[ [  0,  0,  2, -2,  0 ], [     -22,      0   ], [     0,    0   ] ],
[ [ -1,  0,  2,  0,  1 ], [      21,      0   ], [   -10,    0   ] ],
[ [  0,  2,  0,  0,  0 ], [      17,     -0.1 ], [     0,    0   ] ],
[ [  0,  2,  2, -2,  2 ], [     -16,      0.1 ], [     7,    0   ] ],
[ [ -1,  0,  0,  2,  1 ], [      16,      0   ], [    -8,    0   ] ],
[ [  0,  1,  0,  0,  1 ], [     -15,      0   ], [     9,    0   ] ],
[ [  1,  0,  0, -2,  1 ], [     -13,      0   ], [     7,    0   ] ],
[ [  0, -1,  0,  0,  1 ], [     -12,      0   ], [     6,    0   ] ],
[ [  2,  0, -2,  0,  0 ], [      11,      0   ], [     0,    0   ] ],
[ [ -1,  0,  2,  2,  1 ], [     -10,      0   ], [     5,    0   ] ],
[ [  1,  0,  2,  2,  2 ], [      -8,      0   ], [     3,    0   ] ],
[ [  1,  1,  0, -2,  0 ], [      -7,      0   ], [     0,    0   ] ],
[ [  0,  1,  2,  0,  2 ], [       7,      0   ], [    -3,    0   ] ],
[ [  0, -1,  2,  0,  2 ], [      -7,      0   ], [     3,    0   ] ],
[ [  0,  0,  2,  2,  1 ], [      -7,      0   ], [     3,    0   ] ],
[ [ -2,  0,  0,  2,  1 ], [      -6,      0   ], [     3,    0   ] ],
[ [  1,  0,  0,  2,  0 ], [       6,      0   ], [     0,    0   ] ],
[ [  2,  0,  2, -2,  2 ], [       6,      0   ], [    -3,    0   ] ],
[ [  0,  0,  0,  2,  1 ], [      -6,      0   ], [     3,    0   ] ],
[ [  1,  0,  2, -2,  1 ], [       6,      0   ], [    -3,    0   ] ],
[ [  0, -1,  2, -2,  1 ], [      -5,      0   ], [     3,    0   ] ],
[ [  0,  0,  0, -2,  1 ], [      -5,      0   ], [     3,    0   ] ],
[ [  1, -1,  0,  0,  0 ], [       5,      0   ], [     0,    0   ] ],
[ [  2,  0,  2,  0,  1 ], [      -5,      0   ], [     3,    0   ] ],
[ [  2,  0,  0, -2,  1 ], [       4,      0   ], [    -2,    0   ] ],
[ [  0,  1,  2, -2,  1 ], [       4,      0   ], [    -2,    0   ] ],
[ [  1,  0,  0, -1,  0 ], [      -4,      0   ], [     0,    0   ] ],
[ [  0,  1,  0, -2,  0 ], [      -4,      0   ], [     0,    0   ] ],
[ [  1,  0, -2,  0,  0 ], [       4,      0   ], [     0,    0   ] ],
[ [  0,  0,  0,  1,  0 ], [      -4,      0   ], [     0,    0   ] ],
[ [ -2,  0,  2,  0,  2 ], [      -3,      0   ], [     1,    0   ] ],
[ [  1, -1,  0, -1,  0 ], [      -3,      0   ], [     0,    0   ] ],
[ [  1,  1,  0,  0,  0 ], [      -3,      0   ], [     0,    0   ] ],
[ [  1,  0,  2,  0,  0 ], [       3,      0   ], [     0,    0   ] ],
[ [  1, -1,  2,  0,  2 ], [      -3,      0   ], [     1,    0   ] ],
[ [ -1, -1,  2,  2,  2 ], [      -3,      0   ], [     1,    0   ] ],
[ [  3,  0,  2,  0,  2 ], [      -3,      0   ], [     1,    0   ] ],
[ [  0, -1,  2,  2,  2 ], [      -3,      0   ], [     1,    0   ] ],
[ [  0, -2,  2, -2,  1 ], [      -2,      0   ], [     1,    0   ] ],
[ [ -2,  0,  0,  0,  1 ], [      -2,      0   ], [     1,    0   ] ],
[ [  1,  1,  2,  0,  2 ], [       2,      0   ], [    -1,    0   ] ],
[ [ -1,  0,  2, -2,  1 ], [      -2,      0   ], [     1,    0   ] ],
[ [  2,  0,  0,  0,  1 ], [       2,      0   ], [    -1,    0   ] ],
[ [  1,  0,  0,  0,  2 ], [      -2,      0   ], [     1,    0   ] ],
[ [  3,  0,  0,  0,  0 ], [       2,      0   ], [     0,    0   ] ],
[ [  0,  0,  2,  1,  2 ], [       2,      0   ], [    -1,    0   ] ],
[ [ -1,  0,  2,  4,  2 ], [      -2,      0   ], [     1,    0   ] ],
[ [  2,  0, -2,  0,  1 ], [       1,      0   ], [     0,    0   ] ],
[ [  2,  1,  0, -2,  0 ], [       1,      0   ], [     0,    0   ] ],
[ [  0,  0, -2,  2,  1 ], [       1,      0   ], [     0,    0   ] ],
[ [  0,  1, -2,  2,  0 ], [      -1,      0   ], [     0,    0   ] ],
[ [  0,  1,  0,  0,  2 ], [       1,      0   ], [     0,    0   ] ],
[ [ -1,  0,  0,  1,  1 ], [       1,      0   ], [     0,    0   ] ],
[ [  0,  1,  2, -2,  0 ], [      -1,      0   ], [     0,    0   ] ],
[ [ -1,  0,  0,  0,  2 ], [       1,      0   ], [    -1,    0   ] ],
[ [  1,  0,  0, -4,  0 ], [      -1,      0   ], [     0,    0   ] ],
[ [ -2,  0,  2,  2,  2 ], [       1,      0   ], [    -1,    0   ] ],
[ [  2,  0,  0, -4,  0 ], [      -1,      0   ], [     0,    0   ] ],
[ [  1,  1,  2, -2,  2 ], [       1,      0   ], [    -1,    0   ] ],
[ [  1,  0,  2,  2,  1 ], [      -1,      0   ], [     1,    0   ] ],
[ [ -2,  0,  2,  4,  2 ], [      -1,      0   ], [     1,    0   ] ],
[ [ -1,  0,  4,  0,  2 ], [       1,      0   ], [     0,    0   ] ],
[ [  1, -1,  0, -2,  0 ], [       1,      0   ], [     0,    0   ] ],
[ [  2,  0,  2, -2,  1 ], [       1,      0   ], [    -1,    0   ] ],
[ [  2,  0,  2,  2,  2 ], [      -1,      0   ], [     0,    0   ] ],
[ [  1,  0,  0,  2,  1 ], [      -1,      0   ], [     0,    0   ] ],
[ [  0,  0,  4, -2,  2 ], [       1,      0   ], [     0,    0   ] ],
[ [  3,  0,  2, -2,  2 ], [       1,      0   ], [     0,    0   ] ],
[ [  1,  0,  2, -2,  0 ], [      -1,      0   ], [     0,    0   ] ],
[ [  0,  1,  2,  0,  1 ], [       1,      0   ], [     0,    0   ] ],
[ [ -1, -1,  0,  2,  1 ], [       1,      0   ], [     0,    0   ] ],
[ [  0,  0, -2,  0,  1 ], [      -1,      0   ], [     0,    0   ] ],
[ [  0,  0,  2, -1,  2 ], [      -1,      0   ], [     0,    0   ] ],
[ [  0,  1,  0,  2,  0 ], [      -1,      0   ], [     0,    0   ] ],
[ [  1,  0, -2, -2,  0 ], [      -1,      0   ], [     0,    0   ] ],
[ [  0, -1,  2,  0,  1 ], [      -1,      0   ], [     0,    0   ] ],
[ [  1,  1,  0, -2,  1 ], [      -1,      0   ], [     0,    0   ] ],
[ [  1,  0, -2,  2,  0 ], [      -1,      0   ], [     0,    0   ] ],
[ [  2,  0,  0,  2,  0 ], [       1,      0   ], [     0,    0   ] ],
[ [  0,  0,  2,  4,  2 ], [      -1,      0   ], [     0,    0   ] ],
[ [  0,  1,  0,  1,  0 ], [       1,      0   ], [     0,    0   ] ];

#| omitting the terms omitted by Meeus
my constant @NUTATION-COEFFS = [
        [ Nil, &sin, &cos ],
        |@FULL-NUTATION-COEFFS[1..*].grep({ $_[1;1].abs >= 3 })
];

#| return values must be Reals in degrees of angle, not Math::Angle objects
sub nutation-factors( Real $jc --> List ) is export(:test) {
        moon-from-sun-mean( $jc ).deg,            # D,  elongation
        earth-from-perihelion-mean( $jc ).deg,    # M,  Sun's anomaly
        moon-from-perigee-mean( $jc ).deg,        # Mp, Moon's anomaly
        moon-from-node-mean( $jc ).deg,           # F,  arg of latitude
        node-longitude( $jc ).deg                 # O,  longitude of node
}

#| generic nutation function: the heart of this implementation
#|   of the 1980 theory
#| The first row of @NUTATION-COEFFS contains, not subrows, but the
#| three elements, Nil, &sin, &cos
#|      @NUTATION-COEFFS[0] = [Nil, &sin, &cos];
#| and all the remaining rows contain three arrays each, the first
#| being the inner coefficients (multipliers of the five angles),
#| the second being the outer coefficients of the sine terms, and
#| the third being the outer coefficients of the cosine terms. So
#| we select the inner coefficients with first-index 0, and we
#| select the component (longitude or obliquity) with the
#| first-index 1 or 2 respectively, passed as the $index parameter.
sub nutation( Real $jc, Int $index, @angles = nutation-factors($jc)
--> Math::Angle ) {
        my @argument = @NUTATION-COEFFS[1..*].map({ $_[0] }).map({
                [+] ( @angles Z* @$_ )
        });
        my &trigfxn = @NUTATION-COEFFS[0;$index];
        my @coefficient = @NUTATION-COEFFS[1..*].map({ $_[$index] }).map({
                hlinear( $jc, |@$_ )
        });
        my $sum = 0;
        for ( (@coefficient Z @argument).sort({$^a[0].abs <=> $^b[0].abs}) ) {
                next unless $_[0];
                $sum += $_[0] * &trigfxn( $_[1] )
        }
        norm-sec( $sum / 10000 )
}

#  Δψ & Δε : the parameter @angles is provided so that we don't compute
#  the nutation factors twice here
sub nutation-components( Real $jc, @angles = nutation-factors($jc)
--> List ) is export {
        nutation( $jc, 1, @angles ),     #  Δψ
        nutation( $jc, 2, @angles )      #  Δε
}

#  Δψ
sub nutation-in-longitude-iau1980( Real $jc, @angles = nutation-factors($jc)
--> Math::Angle ) is export {
        nutation( $jc, 1, @angles )
}

#  Δε
sub nutation-in-obliquity-iau1980( Real $jc, @angles = nutation-factors($jc)
--> Math::Angle ) is export {
        nutation( $jc, 2, @angles )
}

# We make use of the same MEAN-OBLIQUITY-BASIS constant given above.

#| Lasker's formula for ε0 (22.3, p 147) is a polynomial of degree 10
#| and is accurate to within 1/100 arcsecond in its domain of of no more
#| than 100 centuries before or after the epoch.
sub earth-obliquity-mean-h10( $jc, :$force = False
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
sub earth-obliquity-true-h10iau( $jc --> Math::Angle ) is export {
        earth-obliquity-mean-h10($jc) + nutation-in-obliquity-iau1980($jc)
}

# vi: expandtab shiftwidth=8
