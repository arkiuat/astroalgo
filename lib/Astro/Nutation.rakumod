unit module Astro::Nutation:ver<0.1.0>:auth<codeberg:arkiuat>;
use Math::Angle;
use Math::Horner;
# $jc is measured in centuries from epoch J2000.0 (2451545.0) throughout!
# All of the functions in this module take an argument $jc which is
# Julian centuries from the epoch J2000.0 given in TT (UT1 + Δ T)
#
# When full accuracy is not needed (nearest arcsecond suffices), use
#       nutation-in-longitude-linear($jc)               for Δ ψ  and
#       nutation-in-obliquity-linear($jc)               for Δ ε

# The following five functions are used both in the imprecise method (immediately
# following) and the precise (1980 IAU theory) method (further below).
# All five are defined on p 144, ch 22, Meeus 1998.

#| D
sub moon-sun-mean-elongation( $jc --> Math::Angle ) {
        cubic-on-jc( $jc, 297.85036, 445267.111480, -0.0019142, 1/189474 )
}

#| M
sub earth-sun-mean-anomaly( $jc --> Math::Angle ) {
        cubic-on-jc( $jc, 357.52772,  35999.050340, -0.0001603, 1/300000 )
}

#| M′
sub moon-mean-anomaly( $jc --> Math::Angle ) {
        cubic-on-jc( $jc, 134.96298, 477198.867398,  0.0086972, 1/ 56250 )
}

#| F
sub moon-argument-of-latitude( $jc --> Math::Angle ) {
        cubic-on-jc( $jc,  93.27191, 483202.017538, -0.0036825, 1/327270 )
}

#| Specifically, this is the longitude of the ascending node of the Moon's
#| mean orbit on the ecliptic, measured from the mean equinox of date.
#| Ω
sub node-longitude( $jc --> Math::Angle ) {
        cubic-on-jc( $jc, 125.04452,   -1934.136261, 0.0020708, 1/450000 )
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
        linear-on-jc( $jc, 125.04452,   -1934.136261 )
}

#| L
sub sun-mean-longitude( $jc --> Math::Angle ) {
        linear-on-jc( $jc, 280.4665,  36000.7698 )
} #= note this is different from Astro::Sun::mean-longitude


#| L′
sub moon-mean-longitude( $jc --> Math::Angle ) {
        linear-on-jc( $jc, 218.3165, 481267.8813 )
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
