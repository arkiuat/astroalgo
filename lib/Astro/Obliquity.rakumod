unit module Astro::Obliquity:ver<0.1.0>:auth<codeberg:arkiuat>:api<0>;
use Math::Angle;
use Math::Horner;
# functions for computing obliquity, nutation in obliquity, and nutation in celestial longitude

# BUG: the bug I'm currently dealing with has to do with the fact that I've defined
# some horner functions in terms of whether they are operating on degrees or on
# arcseconds, but the mean-obliquity expressions have a constant term in degrees
# but all the remaining terms in arcseconds
#
# Try falling back to the old position in which you were trying to do everything in
# arcseconds, passing in MEAN-OBLIQUITY-BASIS in arcseconds
# (i. e. MEAN-OBLIQUITY-BASIS.deg * 3600)
#
# Right now what you have is a hack in which you're calling the -deg form of the
# function even though all the non-constant terms have coefficients expressed in
# arcseconds.


# Time is in TD nycthemera from epoch J2000.0 (2451545.0) throughout!
# All of the functions in this module take a time parameter which is always
# some fraction of Julian days from the epoch J2000.0 given in TT (UT1 + Δ T)
# $jc = $jde/36525; $jmyr = $jde/3652500

sub true-obliquity( $jc --> Math::Angle ) is export {
#       equator-ecliptic-mean-obliquity($jc/100) + nutation-in-obliquity($jc)       # NYI
        equator-ecliptic-mean-obliquity($jc/100) + nutation-in-obliquity-linear($jc)
}

# true-obliquity is the full precision version: use true-obliquity-cubic only when
# you are running into resource limitations and can accept lower precision
sub true-obliquity-cubic( $jc --> Math::Angle ) is export {
        equator-ecliptic-mean-obliquity-cubic($jc) + nutation-in-obliquity-linear($jc)
}

#my constant MEAN-OBLIQUITY-BASIS = Math::Angle.new( :23deg, :26min, :sec(21.448) );
constant MEAN-OBLIQUITY-BASIS = Math::Angle.new( :23deg, :26min, :sec(21.448) );

=begin comment 
# REIMPLEMENTING THESE TWO FROM SCRATCH TO FIND BUG
sub equator-ecliptic-mean-obliquity-cubic( $jc,
                                          :$force = False
--> Math::Angle ) is export {
        if $jc.abs > 40 {               # imprecision ~ 10 arcsec
                fail 'use equator-ecliptic-mean-obliquity instead'unless $force;
                warn 'equator-ecliptic-mean-obliquity-cubic will be very imprecise'
        }
        elsif $jc.abs > 20 {            # imprecision ~ 1 arcsec
                warn 'equator-ecliptic-mean-obliquity-cubic too imprecise'unless $force;
        }
#       sec-cubic( $jc, MEAN-OBLIQUITY-BASIS.deg,
        deg-cubic( $jc, MEAN-OBLIQUITY-BASIS.deg,
                       -46.8150,
                         0.00059,
                         0.001813
        )
}

#| The time parameter here is *NOT* Julian centuries, but 1/100 of that
#| !!!XXX BEFORE DELETING, TEST THIS AGAIN NOW THAT WE'VE SUPPLIED THE MISSING TERM
sub equator-ecliptic-mean-obliquity( $jmyr,
                                    :$force = False
--> Math::Angle ) is export {
        if $jmyr.abs > 1 {               # imprecision > 2 arcsec
                fail 'beyond precision limit for equator-ecliptic-mean-obliquity' unless $force;
                warn 'equator-ecliptic-mean-obliquity will be inaccurate'
        }
#       angle-polynomial( $jmyr, 'sec', horner-polynomial([
        angle-polynomial( $jmyr, 'deg', horner-polynomial([
                                                MEAN-OBLIQUITY-BASIS.deg,
                                               -4890.93, # we were also missing this entire term!!
                                                  -1.55,
                                                1999.25,
                                                 -51.38,
                                                -249.67,
                                                 -39.05,
                                                   7.12,
                                                  27.87,
                                                   5.79,
                                                   2.45
        ]))
}
=end comment

# remember to re-add the error checking from the commented-out code above
# before you delete it

#| for these two, we can't use the horner-function generator because here the
#| constant term is in degrees but remaining coefficients are in arcseconds/JC.
#| ONCE WE GET THIS PASSING TESTS, then we might want to try again with
#| expressing the constant term in arcseconds (.deg * 3600)
sub equator-ecliptic-mean-obliquity-cubic( $jc --> Math::Angle ) is export {
        MEAN-OBLIQUITY-BASIS + Math::Angle.new(:sec(
                $jc * ( -46.8150 + $jc * ( 0.00059 + $jc * 0.001813 ) )
        ))
}

#| Lasker's mean-obliquity formula (22.3 in Meeus) is a polynomial of degree 10
#| so has 11 coefficients total: the constant term in degrees and the remaining
#| terms in arcseconds/JMyr
sub equator-ecliptic-mean-obliquity( $jmyr --> Math::Angle ) is export {
        my @coeff = [  -4890.93,
                          -1.55,
                        1999.25,
                         -51.38,
                        -249.67,
                         -39.05,
                           7.12,
                          27.87,
                           5.79,
                           2.45 ];
        my $arcsec = 0;
        for @coeff.reverse {
                $arcsec += $_;
                $arcsec *= $jmyr;
        }
        MEAN-OBLIQUITY-BASIS + Math::Angle.new(:sec( $arcsec ));


}

###### NUTATION ################################################################

# When full accuracy is not needed (nearest arcsecond suffices), use
#       nutation-in-longitude-linear($jc)               for Δ ψ  and
#       nutation-in-obliquity-linear($jc)               for Δ ε

# The following five functions are used both in
# 1. the imprecise method (immediately following) and
# 2. the precise (1980 IAU theory) method (further below, NYI).
# The parameter is TD in Julian centuries from the epoch J2000.0;
# all five are defined on p 144, ch 22, Meeus 1998.

#| D
sub moon-sun-mean-elongation( $jc --> Math::Angle ) {
        deg-cubic( $jc, 297.85036, 445267.111480, -0.0019142, 1/189474 )
}

#| M
sub earth-sun-mean-anomaly( $jc --> Math::Angle ) {
        deg-cubic( $jc, 357.52772,  35999.050340, -0.0001603, 1/300000 )
}

#| M′
sub moon-mean-anomaly( $jc --> Math::Angle ) {
        deg-cubic( $jc, 134.96298, 477198.867398,  0.0086972, 1/ 56250 )
}

#| F
sub moon-argument-of-latitude( $jc --> Math::Angle ) {
        deg-cubic( $jc,  93.27191, 483202.017538, -0.0036825, 1/327270 )
}

#| Specifically, this is the longitude of the ascending node of the Moon's
#| mean orbit on the ecliptic, measured from the mean equinox of date.
#| Ω
sub node-longitude( $jc --> Math::Angle ) {
        deg-cubic( $jc, 125.04452,   -1934.136261, 0.0020708, 1/450000 )
}

################################################################################


### imprecise nutation, which gives the following accuracy:
#       nutation in longitude (Δ ψ ): 0.5 arcminutes ( 2 microrad, 400 nanoturns)
#       nutation in obliquity (Δ ε ): 0.1 arcminutes ( 500 nanorad, 80 nanoturns)

#| Δ ψ
sub nutation-in-longitude-linear( $jc --> Math::Angle ) is export {
        Math::Angle.new(:sec(
                  -17.20 * node-longitude-linear($jc).sin
                -   1.32 * (2 * sun-mean-longitude($jc)).sin
                -   0.23 * (2 * moon-mean-longitude($jc)).sin
                +   0.21 * (2 * node-longitude-linear($jc)).sin
        ))
}

#| Δ ε
sub nutation-in-obliquity-linear( $jc --> Math::Angle ) is export {
        Math::Angle.new(:sec(
                    9.20 * node-longitude-linear($jc).cos
                +   0.57 * (2 * sun-mean-longitude($jc)).cos
                +   0.10 * (2 * moon-mean-longitude($jc)).cos
                +   0.09 * (2 * node-longitude-linear($jc)).cos
        ))
}

#| Ω    (less precise)
sub node-longitude-linear( $jc --> Math::Angle ) {
        deg-linear( $jc, 125.04452,   -1934.136261 )
}

#| L
sub sun-mean-longitude( $jc --> Math::Angle ) {
        deg-linear( $jc, 280.4665,  36000.7698 )
} #= note this is different from Astro::Sun::mean-longitude


#| L′
sub moon-mean-longitude( $jc --> Math::Angle ) {
        deg-linear( $jc, 218.3165, 481267.8813 )
}


################################################################################

### precise nutation according to the 1980 IAU Theory of Nutation

# the long list of constants for these (@coefficients_nut1980) is taken from
# https://astrogreg.com/snippets/nutation1980/nutation1980.html

=begin comment
Here the coefficients are presented in the same order as in the
"Explanatory Supplement to the Astronomical Almanac 1992", which
is the same order used in NASA's SPICE library, and IAU's SOFA.

There are nine coefficients in each row, and these are (by index):
0 - 4 multipliers for D, M, M', F, and Ω  respectively
5 - 6 coefficients of the sine of the argument (Δ ψ )
7 - 8 coefficients of the cosine of the argument (Δ ε )

D is moon-sun-mean-elongation,
M is earth-sun-mean-anomaly,
M′is moon-mean-anomaly,
F is moon-argument-of-latitude, and
Ω  is longitude of the ascending node of the Moon's mean orbit on
      the ecliptic, measured from the mean equinox of date.

To compute with these, they should be sorted from least significant to
most significant, then accumulated in that order to prevent floating
point rounding.
=end comment

#| Table 3.222.1  (Table 22.A on pp 144-5 of Meeus 1998 is an abridgement of this)
#| These should be spaced out evenly with signs and radix points aligned,
#| but do that with code, not by hand.
my constant @coefficients_nut1980 = [
    [0, 0, 0, 0, 1, -171996.0, -174.2, 92025.0, 8.9],
    [0, 0, 0, 0, 2, 2062.0, 0.2, -895.0, 0.5],
    [-2, 0, 2, 0, 1, 46.0, 0.0, -24.0, 0.0],
    [2, 0, -2, 0, 0, 11.0, 0.0, 0.0, 0.0],
    [-2, 0, 2, 0, 2, -3.0, 0.0, 1.0, 0.0],
    [1, -1, 0, -1, 0, -3.0, 0.0, 0.0, 0.0],
    [0, -2, 2, -2, 1, -2.0, 0.0, 1.0, 0.0],
    [2, 0, -2, 0, 1, 1.0, 0.0, 0.0, 0.0],
    [0, 0, 2, -2, 2, -13187.0, -1.6, 5736.0, -3.1],
    [0, 1, 0, 0, 0, 1426.0, -3.4, 54.0, -0.1],
    [0, 1, 2, -2, 2, -517.0, 1.2, 224.0, -0.6],
    [0, -1, 2, -2, 2, 217.0, -0.5, -95.0, 0.3],
    [0, 0, 2, -2, 1, 129.0, 0.1, -70.0, 0.0],
    [2, 0, 0, -2, 0, 48.0, 0.0, 1.0, 0.0],
    [0, 0, 2, -2, 0, -22.0, 0.0, 0.0, 0.0],
    [0, 2, 0, 0, 0, 17.0, -0.1, 0.0, 0.0],
    [0, 1, 0, 0, 1, -15.0, 0.0, 9.0, 0.0],
    [0, 2, 2, -2, 2, -16.0, 0.1, 7.0, 0.0],
    [0, -1, 0, 0, 1, -12.0, 0.0, 6.0, 0.0],
    [-2, 0, 0, 2, 1, -6.0, 0.0, 3.0, 0.0],
    [0, -1, 2, -2, 1, -5.0, 0.0, 3.0, 0.0],
    [2, 0, 0, -2, 1, 4.0, 0.0, -2.0, 0.0],
    [0, 1, 2, -2, 1, 4.0, 0.0, -2.0, 0.0],
    [1, 0, 0, -1, 0, -4.0, 0.0, 0.0, 0.0],
    [2, 1, 0, -2, 0, 1.0, 0.0, 0.0, 0.0],
    [0, 0, -2, 2, 1, 1.0, 0.0, 0.0, 0.0],
    [0, 1, -2, 2, 0, -1.0, 0.0, 0.0, 0.0],
    [0, 1, 0, 0, 2, 1.0, 0.0, 0.0, 0.0],
    [-1, 0, 0, 1, 1, 1.0, 0.0, 0.0, 0.0],
    [0, 1, 2, -2, 0, -1.0, 0.0, 0.0, 0.0],
    [0, 0, 2, 0, 2, -2274.0, -0.2, 977.0, -0.5],
    [1, 0, 0, 0, 0, 712.0, 0.1, -7.0, 0.0],
    [0, 0, 2, 0, 1, -386.0, -0.4, 200.0, 0.0],
    [1, 0, 2, 0, 2, -301.0, 0.0, 129.0, -0.1],
    [1, 0, 0, -2, 0, -158.0, 0.0, -1.0, 0.0],
    [-1, 0, 2, 0, 2, 123.0, 0.0, -53.0, 0.0],
    [0, 0, 0, 2, 0, 63.0, 0.0, -2.0, 0.0],
    [1, 0, 0, 0, 1, 63.0, 0.1, -33.0, 0.0],
    [-1, 0, 0, 0, 1, -58.0, -0.1, 32.0, 0.0],
    [-1, 0, 2, 2, 2, -59.0, 0.0, 26.0, 0.0],
    [1, 0, 2, 0, 1, -51.0, 0.0, 27.0, 0.0],
    [0, 0, 2, 2, 2, -38.0, 0.0, 16.0, 0.0],
    [2, 0, 0, 0, 0, 29.0, 0.0, -1.0, 0.0],
    [1, 0, 2, -2, 2, 29.0, 0.0, -12.0, 0.0],
    [2, 0, 2, 0, 2, -31.0, 0.0, 13.0, 0.0],
    [0, 0, 2, 0, 0, 26.0, 0.0, -1.0, 0.0],
    [-1, 0, 2, 0, 1, 21.0, 0.0, -10.0, 0.0],
    [-1, 0, 0, 2, 1, 16.0, 0.0, -8.0, 0.0],
    [1, 0, 0, -2, 1, -13.0, 0.0, 7.0, 0.0],
    [-1, 0, 2, 2, 1, -10.0, 0.0, 5.0, 0.0],
    [1, 1, 0, -2, 0, -7.0, 0.0, 0.0, 0.0],
    [0, 1, 2, 0, 2, 7.0, 0.0, -3.0, 0.0],
    [0, -1, 2, 0, 2, -7.0, 0.0, 3.0, 0.0],
    [1, 0, 2, 2, 2, -8.0, 0.0, 3.0, 0.0],
    [1, 0, 0, 2, 0, 6.0, 0.0, 0.0, 0.0],
    [2, 0, 2, -2, 2, 6.0, 0.0, -3.0, 0.0],
    [0, 0, 0, 2, 1, -6.0, 0.0, 3.0, 0.0],
    [0, 0, 2, 2, 1, -7.0, 0.0, 3.0, 0.0],
    [1, 0, 2, -2, 1, 6.0, 0.0, -3.0, 0.0],
    [0, 0, 0, -2, 1, -5.0, 0.0, 3.0, 0.0],
    [1, -1, 0, 0, 0, 5.0, 0.0, 0.0, 0.0],
    [2, 0, 2, 0, 1, -5.0, 0.0, 3.0, 0.0],
    [0, 1, 0, -2, 0, -4.0, 0.0, 0.0, 0.0],
    [1, 0, -2, 0, 0, 4.0, 0.0, 0.0, 0.0],
    [0, 0, 0, 1, 0, -4.0, 0.0, 0.0, 0.0],
    [1, 1, 0, 0, 0, -3.0, 0.0, 0.0, 0.0],
    [1, 0, 2, 0, 0, 3.0, 0.0, 0.0, 0.0],
    [1, -1, 2, 0, 2, -3.0, 0.0, 1.0, 0.0],
    [-1, -1, 2, 2, 2, -3.0, 0.0, 1.0, 0.0],
    [-2, 0, 0, 0, 1, -2.0, 0.0, 1.0, 0.0],
    [3, 0, 2, 0, 2, -3.0, 0.0, 1.0, 0.0],
    [0, -1, 2, 2, 2, -3.0, 0.0, 1.0, 0.0],
    [1, 1, 2, 0, 2, 2.0, 0.0, -1.0, 0.0],
    [-1, 0, 2, -2, 1, -2.0, 0.0, 1.0, 0.0],
    [2, 0, 0, 0, 1, 2.0, 0.0, -1.0, 0.0],
    [1, 0, 0, 0, 2, -2.0, 0.0, 1.0, 0.0],
    [3, 0, 0, 0, 0, 2.0, 0.0, 0.0, 0.0],
    [0, 0, 2, 1, 2, 2.0, 0.0, -1.0, 0.0],
    [-1, 0, 0, 0, 2, 1.0, 0.0, -1.0, 0.0],
    [1, 0, 0, -4, 0, -1.0, 0.0, 0.0, 0.0],
    [-2, 0, 2, 2, 2, 1.0, 0.0, -1.0, 0.0],
    [-1, 0, 2, 4, 2, -2.0, 0.0, 1.0, 0.0],
    [2, 0, 0, -4, 0, -1.0, 0.0, 0.0, 0.0],
    [1, 1, 2, -2, 2, 1.0, 0.0, -1.0, 0.0],
    [1, 0, 2, 2, 1, -1.0, 0.0, 1.0, 0.0],
    [-2, 0, 2, 4, 2, -1.0, 0.0, 1.0, 0.0],
    [-1, 0, 4, 0, 2, 1.0, 0.0, 0.0, 0.0],
    [1, -1, 0, -2, 0, 1.0, 0.0, 0.0, 0.0],
    [2, 0, 2, -2, 1, 1.0, 0.0, -1.0, 0.0],
    [2, 0, 2, 2, 2, -1.0, 0.0, 0.0, 0.0],
    [1, 0, 0, 2, 1, -1.0, 0.0, 0.0, 0.0],
    [0, 0, 4, -2, 2, 1.0, 0.0, 0.0, 0.0],
    [3, 0, 2, -2, 2, 1.0, 0.0, 0.0, 0.0],
    [1, 0, 2, -2, 0, -1.0, 0.0, 0.0, 0.0],
    [0, 1, 2, 0, 1, 1.0, 0.0, 0.0, 0.0],
    [-1, -1, 0, 2, 1, 1.0, 0.0, 0.0, 0.0],
    [0, 0, -2, 0, 1, -1.0, 0.0, 0.0, 0.0],
    [0, 0, 2, -1, 2, -1.0, 0.0, 0.0, 0.0],
    [0, 1, 0, 2, 0, -1.0, 0.0, 0.0, 0.0],
    [1, 0, -2, -2, 0, -1.0, 0.0, 0.0, 0.0],
    [0, -1, 2, 0, 1, -1.0, 0.0, 0.0, 0.0],
    [1, 1, 0, -2, 1, -1.0, 0.0, 0.0, 0.0],
    [1, 0, -2, 2, 0, -1.0, 0.0, 0.0, 0.0],
    [2, 0, 0, 2, 0, 1.0, 0.0, 0.0, 0.0],
    [0, 0, 2, 4, 2, -1.0, 0.0, 0.0, 0.0],
    [0, 1, 0, 1, 0, 1.0, 0.0, 0.0, 0.0],
];

# vi: expandtab shiftwidth=8
